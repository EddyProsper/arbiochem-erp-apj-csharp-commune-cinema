# Passation Codex — Arbiochem, cinéma et commune

État documentaire au **13 décembre 2026**. Ce fichier sert à démarrer une nouvelle conversation. Il ne remplace pas une vérification du code, de la base et du navigateur au moment d'un nouvel aléa.

## Message à donner à la nouvelle conversation

> Lis `PASSATION_EXAMEN_2026-12-13.md` dans la racine du dépôt avant de travailler. Examine le code réellement présent et l'état Oracle actuel. Si mon message commence par **« Simulation examen rapide sur ARBIOCHEMSTANDARD — maximum 5 minutes : »**, traite l'énoncé comme un aléa chronométré : implémente directement le parcours minimal complet, compile, teste les règles et le rendu, puis réponds brièvement avec les preuves et les limites. Le délai de cinq minutes est un objectif de priorité, jamais une raison d'affirmer qu'un test non exécuté a réussi.

L'ancien `PASSATION_NOUVELLE_CONVERSATION_CODEX.md` date d'octobre. Les anciens `arbiochem-dotnet/README.md` et `arbiochem-dotnet/FONCTIONNEMENT_CINEMA_DOTNET.md` contiennent des descriptions de migration partielle datant du 2 décembre ; **vérifier le code actuel** avant de reprendre leurs conclusions.

## Dépôt et environnement

- Racine locale : `C:\Users\Eddy\Videos\S5\projet-standard - Copie\projet-standard - Copie`.
- Dépôt public : <https://github.com/EddyProsper/arbiochem-erp-apj-csharp-commune-cinema> ; branche `main`.
- ERP Java/APJ : `arbiochem-ejb/` et `arbiochem-war/`, Tomcat sur `http://localhost:8080/arbiochem/`.
- Solution .NET 10 : `arbiochem-dotnet/Arbiochem.slnx`, application ASP.NET Core `Arbiochem.Web` sur `http://127.0.0.1:5281`.
- Base commune ERP + .NET : Oracle XE, service `XEPDB1`, schéma d'examen **`ARBIOCHEMSTANDARD`**. La connexion locale se lit dans `arbiochem-ejb/src/java/apj.properties`, fichier ignoré par Git. Ne jamais copier mot de passe, clé, jeton ou export Oracle dans une réponse ou un commit.
- `apj-core.jar` et `apj-core2.jar` restent des bibliothèques Java ; `arbiochem-dotnet/APJ.Core/` et `APJ.Core2/` produisent des DLL C# utilisées par ASP.NET Core, **pas par Tomcat**. Le port C# couvre le sous-ensemble requis, pas tout APJ Java.

### Commandes de départ

Depuis la racine du dépôt, en PowerShell :

```powershell
docker start oracle-xe
& .\utiliser-base-examen.ps1
```

`docker start` qui affiche `oracle-xe` indique seulement le démarrage du conteneur ; vérifier ensuite que la base répond. `utiliser-base-examen.ps1` lit `apj.properties`, construit et teste .NET, déploie Java/Tomcat, applique les menus et démarre le service .NET avec un secret SSO commun. `& .\demarrer-commune.ps1` s'appuie sur ce démarrage intégré si le secret n'existe pas déjà. Options utiles : `-SansDeploiement` pour construire/tester sans démarrer l'ERP, `-SansTestsDotNet` pour éviter une relance des tests. Ne pas utiliser ces options comme preuve de validation complète.

Pour une vérification rapide ciblée :

```powershell
dotnet build .\arbiochem-dotnet\Arbiochem.slnx
dotnet test .\arbiochem-dotnet\Arbiochem.slnx
git status -sb
```

Les tests Oracle exigent la connexion locale `APJ_ORACLE_CONNECTION` et certains commutateurs d'intégration définis par le script. Vérifier le schéma courant avant toute écriture : `SELECT USER FROM dual` et `SELECT sys_context('USERENV','SERVICE_NAME') FROM dual`. Ne pas confondre `ARBIOCHEMSTANDARD` et `ARBIOCHEMTRAINING`.

## Architecture et accès depuis l'ERP

La connexion se fait **une seule fois dans l'ERP Java**. Dans le menu :

- **Cinéma** : `arbiochem-war/web/pages/cinema/cinema-dotnet.jsp` lit l'utilisateur ERP, signe une URL SSO et affiche `http://localhost:5281/cinema` dans l'interface habituelle via une iframe. Les opérations métier sont dans `Arbiochem.Cinema`, le contrôleur et les vues Razor, pas dans cette JSP de liaison.
- **Commune** : `arbiochem-war/web/pages/commune/commune-entree.jsp` lit la session ERP et redirige vers `/commune/sso`. Les pages communales sont directement en Razor ; il n'y a ni iframe `cinema-dotnet.jsp`, ni seconde page de connexion. `CommuneAuthController.cs` vérifie la signature et ouvre le cookie .NET.
- Les deux utilisent `CINEMA_SSO_SECRET` partagé au démarrage. Ne pas ouvrir `/cinema/connexion` ou `/commune/acces-erp` comme parcours utilisateur : ces routes indiquent d'ouvrir le module depuis le menu ERP.
- Menus Oracle : `sql/2026-12-02-cinema-dotnet-menu.sql` et `sql/2026-12-13-commune-menu.sql`.

### Cinéma C# — fichiers à ouvrir d'abord

| Fonction | Fichier actuel |
| --- | --- |
| Routes et actions utilisateur | `arbiochem-dotnet/Arbiochem.Web/Controllers/CinemaController.cs` |
| Plan, réservations, achats | `arbiochem-dotnet/Arbiochem.Web/Views/Cinema/Index.cshtml` |
| Films, salles, séances, tarifs et remises | `arbiochem-dotnet/Arbiochem.Web/Views/Cinema/Admin.cshtml` |
| Séance, plan, réservation, annulation | `arbiochem-dotnet/Arbiochem.Cinema/Services/CinemaService.cs` |
| Film, salle, tarifs datés, remises | `arbiochem-dotnet/Arbiochem.Cinema/Services/CinemaAdministration.cs` |
| Prix/remises | `arbiochem-dotnet/Arbiochem.Cinema/Services/CinemaPricing.cs` |
| Achat, facture ERP, caisse | `arbiochem-dotnet/Arbiochem.Cinema/Services/CinemaFinance.cs` |
| Historiques, affichage et remise à zéro de test | `CinemaConsultation.cs`, `CinemaDisplay.cs`, `CinemaReset.cs` dans ce même dossier |
| Schéma Oracle initial et migrations | `sql/2026-11-10-module-cinema.sql`, `sql/2026-11-12-cinema-tarifs-dates.sql`, `sql/2026-11-19-cinema-remises.sql` |
| Tests | `arbiochem-dotnet/Arbiochem.Tests/CinemaPricingTests.cs`, `CinemaOracleIntegrationTests.cs`, `CinemaFinanceIntegrationTests.cs` |

Règles à conserver : une place est occupée pour le **couple séance + place** ; réservée ou vendue, elle n'est plus sélectionnable. La réservation crée `CINEMA_RESERVATION` et des `CINEMA_BILLET` réservés, sans facture. L'achat direct ou la validation d'une réservation exige caisse et mode explicites ; `CinemaFinance.Acheter` / `AcheterReservation` créent achat, facture ERP, paiement et liens dans la transaction prévue par le service. Vérifier les écritures et les sommes réellement enregistrées avant d'affirmer qu'un paiement est complet. Le contrôle de concurrence repose notamment sur les verrous Oracle et l'unicité `UK_CIN_BILLET_ACTIF`. `CinemaService.CreerSeance` contrôle les chevauchements d'une salle.

Le tarif dépend du film, de la rangée et de la version `CINEMA_TARIF_DATE.DATE_EFFET` applicable à la **date de début de la séance**. Un prix modifié vendredi s'applique aux séances de vendredi et après, pas à celles d'avant. `CINEMA_BILLET.PRIX_APPLIQUE` fige le prix historique. Les remises `CINEMA_REMISE` se calculent sur les places de la **même opération** : par exemple 4 A donnent 50 % sur une seule B si cette règle existe ; 5 B sélectionnées ne signifient pas 5 B remisées. La configuration actuelle des tarifs/remises doit être lue en base, jamais déduite d'une ancienne capture.

Tables repères : `CINEMA_FILM`, `CINEMA_SALLE`, `CINEMA_RANGEE`, `CINEMA_PLACE`, `CINEMA_SEANCE`, `CINEMA_TARIF`, `CINEMA_TARIF_DATE`, `CINEMA_REMISE`, `CINEMA_RESERVATION`, `CINEMA_BILLET`, `CINEMA_ACHAT`, `CINEMA_PAIEMENT`, puis les tables ERP `VENTE`, `VENTE_DETAILS`, `MOUVEMENTCAISSE`, `LIAISONPAIEMENT` et les écritures comptables. Lire les définitions SQL réelles avant une migration.

### Commune C# — fichiers à ouvrir d'abord

Guide actuel : `arbiochem-dotnet/COMMUNE_APJ_CSHARP.md`.

- `Arbiochem.Commune/Models/Entites.cs` : entités et mapping APJ C# ; `APJ.Core2/Affichage/PageInsert.cs` : métadonnées `GetFormu().GetChamp(...)` utilisées dans les formulaires Razor.
- `CommuneService.cs` : communes, fokontany, personnes, logements, résidences, déplacements, population et dates.
- `CommuneEtatCivil.cs` : préparation/confirmation des naissances, mariage, divorce, décès.
- `CommuneAdministration.cs` : types d'actes, demandes et impositions.
- `CommuneFinance.cs` : facture ERP, encaissement partiel, caisse et lettrage ; **la validation d'une demande n'invente pas son paiement**.
- `CommuneConsultation.cs` : fiches et documents ; `CommuneController.cs`, `Views/Commune/*.cshtml`, `wwwroot/css/commune.css` : routes et interface.
- `CommuneOracleIntegrationTests.cs` : tests ciblés. Schéma et données : `sql/2026-12-13-commune-*.sql`. Les scripts `commune-finance-upgrade*.sql` servent à mettre à jour une installation antérieure, pas à être lancés systématiquement sur une base neuve.

Repères de données : `COM_COMMUNE` → `COM_FOKONTANY` → `COM_LOGEMENT` ; `COM_PERSONNE` → `COM_RESIDENCE` ; `COM_DECL_NAISSANCE` → `COM_NAISSANCE` ; `COM_TYPE_ACTE` → `COM_DEMANDE_ACTE` → `VENTE` ; `COM_LOGEMENT` → `COM_IMPOSITION` → `VENTE` ; `COM_PAIEMENT` relie les règlements aux mouvements de caisse ERP. Le tarif et le montant d'une demande sont figés lors de sa création : changer le tarif du type d'acte ne réécrit pas une ancienne facture.

Le guide communal documente les vérifications du 13 décembre : compilation, cas Oracle ciblés et réponses HTTP locales. Il indique aussi les limites connues (filtres statistiques, gabarits d'impression, saisie chronologique, tuiles de carte). Ne pas transformer ces vérifications passées en preuve d'un nouvel état après modification.

## Protocole d'aléa en cinq minutes

1. **Lire l'énoncé exact** : écran, règle, date d'effet, formule, tables, cas de refus. Identifier le module concerné et le changement minimal. Si l'énoncé modifie une règle existante, le texte du professeur prime sur les anciens exemples.
2. **Inspecter vite** : `rg` sur méthode, table et JSP/Razor ; lire le SQL et le test voisin ; vérifier la base et le schéma. Ne pas inventer une colonne ou une API APJ.
3. **Implémenter de bout en bout** : service C#, mapping/SQL si nécessaire, contrôleur, formulaire Razor et affichage. Pour un changement ERP Java, modifier les classes/JSP correspondantes. Préserver la transaction et les validations de caisse/facture.
4. **Exécuter** : compilation, tests ciblés, cas normal chiffré, cas limite/refus, contrôle Oracle avant/après, ouverture réelle depuis le menu ERP. Un HTTP 200 ou `BUILD SUCCESSFUL` seul ne prouve pas le parcours.
5. **Rendre compte en français** : fichiers changés, formule et exemple, tests réellement exécutés, URL exacte, limites restantes. Prioriser ce compte rendu court quand le sujet est chronométré.

Ne pas lancer une remise à zéro, une suppression de factures ou une migration destructive simplement parce qu'un ancien aléa l'avait demandé. L'autorisation dépend du **nouvel énoncé** et de l'état actuel de la base. Ne pas publier les identifiants locaux. Ne pas promettre qu'un aléa futur est déjà couvert sans avoir reproduit son cas précis.

## Anciennes zones métier encore présentes

Le dépôt contient aussi les prévisions zootechniques et simulations de vente, les avoirs clients, et le flux des poussins. Les guides locaux `GUIDE_ALEA_AVOIRS_CLIENTS_APJ.md`, `GUIDE_MODULE_CINEMA.md` et `GUIDE_REVISION_EXAMEN_APJ_POUSSINS.md` donnent du contexte historique ; certains ne sont pas dans le dépôt public. La prochaine conversation doit les lire seulement si l'aléa les concerne, puis contrôler le code et la base actuels.
