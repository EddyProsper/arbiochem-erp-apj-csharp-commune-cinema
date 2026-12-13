# Cinéma Arbiochem : fonctionnement et état de la migration .NET

Date de vérification : 2 décembre 2026. Ce document décrit **ce qui existe dans le dépôt**, pas une démonstration supposée réussie. Le module Java reste la référence fonctionnelle tant que sa migration financière n'est pas validée. La solution .NET se trouve dans le même dépôt, sous `arbiochem-dotnet/`, mais s'exécute comme un processus ASP.NET Core distinct : une DLL .NET ne peut pas être chargée dans `WEB-INF/lib` par Tomcat. Les deux applications pointent vers la même base Oracle `XEPDB1`, schéma `ARBIOCHEMSTANDARD`, lorsque `APJ_ORACLE_CONNECTION` est configurée pour .NET.

## 1. Repères dans les fichiers

| Rôle | Java actuel | Port .NET actuel |
| --- | --- | --- |
| Métier cinéma | `arbiochem-ejb/src/java/cinema/CinemaService.java` | `Arbiochem.Cinema/Services/CinemaService.cs`, `CinemaAdministration.cs`, `CinemaPricing.cs` |
| Modèles | Classes internes de `CinemaService.java` | `Arbiochem.Cinema/Models/CinemaEntities.cs` |
| Écran séances et places | `arbiochem-war/web/pages/cinema/cinema-plan.jsp` | `Arbiochem.Web/Controllers/CinemaController.cs`, `Views/Cinema/Index.cshtml` **en lecture seule** |
| Configuration | `arbiochem-war/web/pages/cinema/cinema-administration.jsp` | Méthodes dans `CinemaAdministration.cs` ; **pas encore de page .NET de configuration** |
| APJ | `build-file/lib/apj-core.jar`, `apj-core2.jar` | `APJ.Core/`, `APJ.Core2/` : sous-ensemble réimplémenté, pas équivalence complète |
| Base | `sql/2026-11-10-module-cinema.sql`, scripts datés/remises | Même schéma Oracle, aucune nouvelle base |

L'inspection des JAR place `ClassMAPTable`, `ClassEtat`, `ClassMere`, `ClassFille` **et** `CGenUtil` dans `apj-core.jar` ; le nom `apj-core2.jar` ne signifie pas que `CGenUtil` s'y trouve. Les sources de ces classes APJ ne sont pas présentes dans le dépôt. `APJ.Core/Mapping/ClassMAPTable.cs`, `ClassEtat.cs`, `ClassMereFille.cs` et `APJ.Core2/CGenUtil.cs` ne reproduisent que les comportements étudiés. Les projets produisent `APJ.Core.dll` et `APJ.Core2.dll` dans `bin/Debug/net10.0/`, mais les placer dans Tomcat ne les rendrait pas utilisables par Java.

## 2. Tables et liens

```text
CINEMA_FILM ──< CINEMA_SEANCE >── CINEMA_SALLE ──< CINEMA_RANGEE ──< CINEMA_PLACE
      │                 │                                  │                    │
      └──< CINEMA_TARIF_DATE >─────────────────────────────┘                    │
      └──< CINEMA_TARIF      >─────────────────────────────┘                    │
                        CINEMA_REMISE (source/cible = IDs de rangée)            │
                          CINEMA_SEANCE + CINEMA_PLACE ──< CINEMA_BILLET >─────┘
                                                        │            │
                                      CINEMA_RESERVATION ┘            └ CINEMA_ACHAT
                                                                     │        │
                                                               VENTE/VENTE_DETAILS
                                                                              │
                                                          CINEMA_PAIEMENT ── MOUVEMENTCAISSE
                                                                              │
                                                                       LIAISONPAIEMENT
```

`CINEMA_SEANCE.IDFILM` et `IDSALLE` désignent le film et la salle. Les places physiques appartiennent à une rangée et donc à une salle ; leur occupation commerciale est dans `CINEMA_BILLET` pour **une séance précise**. `CINEMA_RESERVATION` est un objet métier distinct ; les billets conservent son ID mais l'achat possède aussi son propre ID. Une réservation ne génère pas de facture. `CINEMA_ACHAT.IDVENTE` relie l'achat à la facture APJ ; `CINEMA_BILLET.IDVENTEDETAIL` relie les billets aux lignes. `CINEMA_PAIEMENT.IDMVTCAISSE` relie le paiement au mouvement de caisse. Le SQL exact des contraintes est `sql/2026-11-10-module-cinema.sql` ; les versions de prix sont dans `sql/2026-11-12-cinema-tarifs-dates.sql`, les remises dans `sql/2026-11-19-cinema-remises.sql`.

## 3. Film, salle, séance et chevauchement

En Java, `CinemaService.creerFilm`, `creerSalle` et `creerSeance` sont appelées par `cinema-administration.jsp`. La salle crée automatiquement ses rangées et places. La séance stocke `IDFILM`, `IDSALLE`, `DATE_DEBUT` et `DATE_FIN`, cette fin étant calculée avec `CINEMA_FILM.DUREE_MINUTES`.

En C#, les correspondants sont `CinemaService.CreerFilm` et `CreerSalle` dans `CinemaAdministration.cs`, puis `CreerSeance` dans `CinemaService.cs`. `CreerSeance` verrouille la ligne de salle (`FOR UPDATE`), cherche un conflit dont `DATE_DEBUT < nouvelleFin` **et** `DATE_FIN > nouveauDébut`, puis insère `CINEMA_SEANCE` et commit. Deux séances exactement contiguës ne se chevauchent donc pas. Le verrou évite que deux programmations simultanées contournent le contrôle applicatif. La création d'une séance et le refus d'un chevauchement ont été testés contre Oracle ; un test de concurrence simultanée reste à faire.

## 4. Tarifs datés et prix figé

Le tarif dépend du **film et de la rangée**, et la version applicable est celle dont `CINEMA_TARIF_DATE.DATE_EFFET` est la plus récente sans dépasser `CINEMA_SEANCE.DATE_DEBUT`. Exemple : 15 000 Ar à partir de lundi, 20 000 Ar à partir de vendredi ; une séance jeudi garde 15 000, une séance vendredi ou samedi prend 20 000. La date est celle de la **séance**, pas celle où l'utilisateur clique sur « réserver ».

En Java, voir `definirTarifsSalle`, `enregistrerTarifDate` et `verrouillerEtTarifer` dans `CinemaService.java`. En C#, `DefinirTarifsSalle` enregistre toutes les rangées d'une salle dans `CINEMA_TARIF` et `CINEMA_TARIF_DATE` sous transaction ; `TarifsFilmSalle`, `ChargerPlan` et `Reserver` cherchent la version applicable. `CinemaPricing.PrixAlaDate` est la règle pure testée sans base. À la réservation, le montant effectivement calculé est copié dans `CINEMA_BILLET.PRIX_APPLIQUE` : une hausse ultérieure du tarif ne réécrit pas le billet ni une facture historique. En Java, `acheterReservation` réutilise ce prix figé.

## 5. Remises entre rangées

`CINEMA_REMISE` stocke `IDSALLE`, `CATEGORIE_RESERVEE` (ID de rangée source), `NOMBRE_PLACE` (seuil), `CATEGORIE_REMISE` (rangée cible), `NOMBRE_PLACE_REMISE` et `VALEUR` (pourcentage). `CinemaService.definirRemisesSalle` en Java et `DefinirRemisesSalle` en C# configurent ces règles. `CinemaPricing.AppliquerRemises` est la version C# de `appliquerRemises` Java : il compte les sièges source dans **la même opération**, calcule `floor(nombreSource / seuil) × nombreCibleRemisable`, puis applique le pourcentage aux sièges cibles dans l'ordre des numéros. Une même place ne reçoit pas deux remises.

Exemples vérifiés par tests unitaires : 4 A donnent 50 % sur **une** B, même si 5 B sont sélectionnées ; 5 C donnent 100 % sur **une** D si la règle est configurée ainsi. Les montants A/B/C/D ne sont pas codés en dur : ils proviennent des tarifs Oracle. Les règles ont été modifiées plusieurs fois pendant les aléas ; ne pas confondre tarif courant et jeu de données historique.

## 6. Plan et disponibilité

En Java, `listerSeances` et `chargerPlan` alimentent `cinema-plan.jsp`. Chaque `CINEMA_PLACE` de la salle est rapprochée d'un `CINEMA_BILLET` de la séance sélectionnée ayant le statut `RESERVEE` ou `VENDUE`. Sans tel billet, la place est `DISPONIBLE`. Une place A1 vendue à 14 h peut donc être disponible à 20 h. La JSP désactive la sélection des places réservées ou vendues.

En .NET, `ListerSeances` et `ChargerPlan` font la même lecture. `ListerReservations` et `ListerAchats` dans `CinemaConsultation.cs` lisent aussi les historiques, le montant figé, le montant payé, le reste et la référence du mouvement de caisse. `CinemaController.Index` affiche `Views/Cinema/Index.cshtml` à `/cinema` : jour et heure, film, salle, statut, nombre de billets vendus et somme des `PRIX_APPLIQUE` des billets vendus, puis les réservations et achats. La couleur verte signifie disponible, orange réservée, rouge vendue. **Il n'y a pas de sélection ni d'action d'achat sur cette page C#** : elle est en lecture seule jusqu'à l'intégration financière et de l'authentification.

## 7. Réservation et annulation

Le parcours Java est `cinema-plan.jsp` → `CinemaService.reserver` → `CINEMA_RESERVATION` + un `CINEMA_BILLET` `RESERVEE` par place. `annulerReservation` passe la réservation et ses billets non vendus à `ANNULEE`, libérant les sièges. En C#, `Reserver` et `AnnulerReservation` reproduisent ce parcours métier, mais ne sont pas encore exposées en HTTP : aucun utilisateur non authentifié ne peut modifier la base par la page C#.

`Reserver` impose séance, client, places et jeton d'opération, verrouille séance et places, vérifie que les places appartiennent à la salle, calcule les tarifs/remises, vérifie l'occupation, puis insère réservation et billets dans **une transaction**. Le jeton unique évite qu'une double soumission crée deux réservations. `AnnulerReservation` n'accepte que `ACTIVE`. La contrainte Oracle `UK_CIN_BILLET_ACTIF` garantit l'unicité de `(IDSEANCE, IDPLACE)` pour les billets `RESERVEE` ou `VENDUE`, même si deux utilisateurs passent la vérification au même instant.

## 8. Achat, facture et caisse : référence Java, non portés en C#

Le parcours métier Java est `cinema-plan.jsp` → `CinemaService.acheter` (achat direct) ou `acheterReservation` (conversion) → `acheterDansTransaction`. Il exige caisse et mode de paiement explicites. `verrouillerEtTarifer` verrouille et contrôle les places ; la conversion n'accepte que les billets de **cette** réservation et de **ce** client. L'achat direct applique les remises du panier ; la conversion reprend les `PRIX_APPLIQUE` figés à la réservation.

Toujours dans la même transaction Oracle, `acheterDansTransaction` crée `CINEMA_ACHAT`, appelle `creerFacture`, transforme/crée les billets `VENDUE`, marque éventuellement la réservation `CONVERTIE`, relie l'achat à `VENTE`, puis appelle `encaisser`. `creerFacture` construit une `Vente` et des `VenteDetailsArbiochem` groupés par rangée ; il appelle `createObject` et `validerObject`, puis compare le montant réel de la facture avec la somme des billets. `encaisser` construit un `MvtCaisse`, appelle aussi `createObject` et `validerObject`, vérifie l'unique `LIAISONPAIEMENT`, enregistre `CINEMA_PAIEMENT` et vérifie le reste à payer. Si une étape échoue, **rollback** : aucune facture seule, aucun billet seul, aucun paiement partiel. Le résultat voulu est une facture entièrement réglée.

Ces appels `Vente`/`MvtCaisse` dépendent d'APJ, de la validation comptable et de règles Java non encore reproduites en .NET. L'inspection de `Vente.validerObject` confirme la génération d'écritures et d'autres effets ; `MvtCaisse.validerObject` génère notamment `LIAISONPAIEMENT`, rattachement de prévision, écritures et lettrage. **Aucune méthode C# d'achat/facturation/caisse n'est livrée**. Un INSERT direct dans `VENTE` ou `MOUVEMENTCAISSE` contournerait ces validations et ne serait pas une migration fidèle. Le module Java doit rester en service pour ces opérations jusqu'à port et tests d'intégration complets. La réinitialisation des documents de démonstration reste également uniquement dans `CinemaService.reinitialiserDonneesTestCinema` Java et sa JSP d'administration ; ne jamais lancer les scripts de nettoyage de manière implicite.

## 9. État vérifié et démarrage

Commande de compilation : `dotnet build arbiochem-dotnet/Arbiochem.slnx --no-restore` : **réussie**, 0 erreur et 0 avertissement. Avec `APJ_ORACLE_CONNECTION` configurée, `dotnet test arbiochem-dotnet/Arbiochem.slnx --no-build` : **8 tests réussis**, 0 échec : 4 tests purs de prix/remises et 4 tests Oracle dans `Arbiochem.Tests/CinemaOracleIntegrationTests.cs`. Ces derniers couvrent la création film/salle/tarifs/remise/séance, l'annulation de séance, le retrait de salle, le refus d'un chevauchement existant, la réservation, le refus d'une double attribution, l'annulation et deux réservations concurrentes sur la même place (une seule réussit). Les lignes créées par les tests sont supprimées de manière ciblée ; le contrôle SQL a trouvé 0 film, 0 salle et 0 réservation portant les préfixes de test. Un contrôle HTTP local de `/cinema` avec Oracle a renvoyé 200, les séances réelles, des sièges, le total vendu, les réservations et les achats.

Pour la page en lecture seule, définir localement `APJ_ORACLE_CONNECTION` avec la chaîne de connexion Oracle du compte autorisé, puis lancer `dotnet run --project arbiochem-dotnet/Arbiochem.Web` et ouvrir `/cinema` sur la même machine. Ne pas publier de mot de passe dans ce dépôt. Tant que l'authentification ERP n'est pas intégrée, le contrôleur refuse les clients non locaux (HTTP 403) et aucune action de mutation n'y est exposée. L'ancienne erreur `ORA-12541` n'est plus présente : le port `127.0.0.1:1521` répond actuellement via un relais local et la connexion SQL au schéma ERP a réussi. Le service Windows Oracle Listener affiche pourtant « arrêté » ; il ne faut pas déduire l'état de la connexion de ce seul service. Les tests C# de facture, caisse, écritures et lettrage **ne sont toujours pas possibles**, car leurs méthodes C# n'existent pas encore.

La dépendance transitive vulnérable `System.Security.Cryptography.Pkcs 8.0.1` est remplacée par `8.0.2` dans `APJ.Core.csproj` ; la restauration et la compilation passent sans avertissement. Il faut encore intégrer une authentification partagée avec l'ERP, connecter le menu Java à l'application .NET via une URL/proxy fiable, porter les opérations financières APJ, puis prouver les scénarios en base. Une conversion des JAR via IKVM a été examinée, mais non retenue dans la solution : le paquet n'a pas pu être restauré sur cette machine pendant l'essai et, même converti, il ne prouverait pas à lui seul l'équivalence des transactions Oracle. Tant que ces étapes manquent, cette solution est un **port partiel**, et les fichiers Java ne doivent pas être supprimés.

## 10. Vérification du script et du rendu (2 décembre 2026)

`utiliser-base-examen.ps1` prépare la connexion `ARBIOCHEMSTANDARD`, compile désormais `arbiochem-dotnet/Arbiochem.slnx` et lance ses tests Oracle avant le déploiement Ant/Tomcat. Sans l'option `-SansDeploiement`, il redémarre Tomcat et démarre aussi le service ASP.NET Core local à `http://127.0.0.1:5281/cinema`. Le commutateur `-SansTestsDotNet` permet de ne pas relancer les tests ; `-SansDeploiement` compile et teste, mais ne déploie pas. Le script ne modifie ni schéma ni données de démonstration en dehors des lignes temporaires créées puis nettoyées par les tests.

Exécution réelle du script complet : compilation .NET 0 erreur/0 avertissement ; 8 tests réussis ; `BUILD SUCCESSFUL` côté Ant ; Tomcat redémarré ; HTTP 200 pour l'accueil ERP `http://127.0.0.1:8080/arbiochem/` et pour `/cinema` .NET. La réponse HTML .NET contient le plan, les réservations et les achats/factures/caisse. L'outil de navigateur intégré était indisponible et la capture Edge a expiré deux fois : **aucun contrôle visuel du rendu n'a pu être validé**. Un code HTTP 200 ne prouve pas l'ergonomie ni les interactions.

Fichiers du parcours actuel : `utiliser-base-examen.ps1` (compilation/démarrage), `Arbiochem.Web/Program.cs` (service ASP.NET Core), `Arbiochem.Web/Controllers/CinemaController.cs` (lecture Oracle locale), `Arbiochem.Web/Views/Cinema/Index.cshtml` (séances, plan, réservations, achats), `Arbiochem.Web/wwwroot/css/site.css` (style), `Arbiochem.Cinema/Services/CinemaService.cs` (séance/plan/réservation), `CinemaAdministration.cs` (configuration), `CinemaPricing.cs` (tarifs/remises), `CinemaConsultation.cs` (historiques). Les deux bibliothèques `APJ.Core.dll` et `APJ.Core2.dll` sont produites par la compilation .NET, mais restent chargées par ASP.NET Core et non par Tomcat.

Le lien « Cinéma » de l'ERP reste dirigé vers les JSP Java. Ce n'est **pas** encore un module intégralement .NET : la page Razor est en consultation seulement, l'authentification ERP n'est pas partagée, et l'achat avec facture, caisse et écritures validées demeure dans `CinemaService.java`. Changer ce lien maintenant supprimerait le parcours financier fonctionnel. La migration complète exige le port et les tests de `Vente.createObject/validerObject`, `MvtCaisse.createObject/validerObject`, `LIAISONPAIEMENT`, des écritures et du lettrage dans une transaction Oracle unique, puis l'intégration sécurisée au menu. Ne pas présenter le service local comme la version finale de l'examen.

## 11. Questions rapides pour la correction

1. **Pourquoi le billet possède-t-il `IDSEANCE` et `IDPLACE` ?** Pour que l'occupation soit propre au couple séance/place, non à la place physique globale.
2. **Qu'est-ce qui bloque deux ventes de A1 ?** Verrouillage dans `verrouillerEtTarifer` et index unique `UK_CIN_BILLET_ACTIF`.
3. **Quand une réservation crée-t-elle une facture ?** Pas lors de `reserver` ; lors de `acheterReservation`/`acheterDansTransaction`, avec paiement confirmé.
4. **Pourquoi le prix ancien ne change-t-il pas ?** `CINEMA_BILLET.PRIX_APPLIQUE` est un instantané, distinct du tarif courant et de ses versions.
5. **Quelle date choisit la version du tarif ?** La date de début de la séance, comparée à `CINEMA_TARIF_DATE.DATE_EFFET`.
6. **Comment calcule-t-on 4 A → 1 B à −50 % ?** `floor(4/4) × 1 = 1` B remisée, les autres B gardent leur prix.
7. **Les factures sont-elles directement dans `CINEMA_ACHAT` ?** Non, `CINEMA_ACHAT.IDVENTE` pointe vers la facture `VENTE` et les billets vers `VENTE_DETAILS`.
8. **Pourquoi la caisse est-elle dans la transaction d'achat ?** Pour annuler facture et billets si l'encaissement ou sa liaison échoue.
9. **La DLL remplace-t-elle le JAR dans Tomcat ?** Non, ASP.NET Core s'exécute séparément et doit partager Oracle et une intégration web sécurisée.
10. **Le module C# est-il prêt pour la démonstration complète ?** Non : prix et remise unitaires passent, mais Oracle, authentification et finance ne sont pas validés/portés.
