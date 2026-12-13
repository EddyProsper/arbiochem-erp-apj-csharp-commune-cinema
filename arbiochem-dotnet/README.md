# Migration APJ / cinéma vers .NET — état réel

Guide détaillé des règles, des tables, du parcours et des limites : [FONCTIONNEMENT_CINEMA_DOTNET.md](FONCTIONNEMENT_CINEMA_DOTNET.md).

Le projet Java d'origine n'a pas été supprimé. Cette solution .NET 10 est **en cours de migration** et ne remplace pas encore l'ERP Java.

## Correspondance vérifiée

Les JAR réels sont `build-file/lib/apj-core.jar` et `build-file/lib/apj-core2.jar`. L'inspection `jar tf` et `javap` situe `bean.ClassMAPTable`, `bean.ClassEtat`, `bean.ClassMere`, `bean.ClassFille` et `bean.CGenUtil` dans **apj-core.jar**. Les sources Java de ces classes ne sont pas présentes dans le dépôt. `apj-core2.jar` contient des classes complémentaires sous `mg/`, `service/`, `modules/` et d'autres packages ; la séparation .NET `APJ.Core` / `APJ.Core2` reste provisoire.

`APJ.Core/Mapping/ClassMAPTable.cs` fournit un mapping par réflexion et des opérations Oracle paramétrées : `InsertAsync`, `UpdateAsync`, `DeleteAsync`, `SearchAsync`. `ClassEtat.cs` et `ClassMereFille.cs` portent uniquement le sous-ensemble nécessaire à ce stade. `APJ.Core2/CGenUtil.cs` porte `save` comme un **INSERT**, conformément au bytecode inspecté de `CGenUtil.save(ClassMAPTable, Connection)` ; ce n'est pas un upsert.

## Règles cinéma à conserver

La référence est `arbiochem-ejb/src/java/cinema/CinemaService.java` et ses tables Oracle existantes. Dans le port C# actuel :

- `Arbiochem.Cinema/Services/CinemaPricing.cs` reprend le dernier tarif `CINEMA_TARIF_DATE` applicable à la **date de la séance**, puis la remise calculée par rangée sur l'ensemble des places de la même opération. Le prix appliqué doit être figé dans `CINEMA_BILLET.PRIX_APPLIQUE`.
- `Arbiochem.Cinema/Services/CinemaService.cs` lit les séances et le plan, refuse le chevauchement en verrouillant la salle, puis réserve sous transaction avec verrouillage de la séance et des places, contrôle d'occupation, jeton d'idempotence et index unique Oracle `UK_CIN_BILLET_ACTIF`. L'annulation rend les billets `ANNULEE`.
- Une place réservée ou vendue est indisponible pour **cette séance seulement**.
- Les règles actuelles de vente Java imposent caisse et mode de paiement explicites, facture et paiement intégral dans la même transaction, avec `Vente`, `VenteDetailsArbiochem`, `MvtCaisse` et `LiaisonPaiement`. **Ces dépendances commerciales ne sont pas encore portées en C#** : achat, facture et encaissement C# ne doivent pas être démontrés comme fonctionnels.

L'énoncé joint contient des exemples plus anciens (A=10 000/B=7 000/C=5 000 et facture impayée avant règlement). Ils contredisent les dernières règles Java et les tarifs configurés ensuite (A=10 000/B=20 000/C=40 000/D=50 000 ; paiement immédiat). Une migration fidèle ne doit pas réintroduire ces anciennes valeurs ou ce parcours différé sans nouvelle décision métier.

Le contrôle des « droits de diffusion » demandé par l'énoncé n'a pas été trouvé dans `CinemaService.creerSeance` ni dans les tables cinéma inspectées : il n'est donc pas présenté comme une règle déjà implémentée.

## Compiler et tester

Depuis la racine du dépôt, `./utiliser-base-examen.ps1` compile et teste la solution .NET sur le même schéma Oracle, déploie l'ERP Java et démarre le service local de consultation .NET sur `http://127.0.0.1:5281/cinema`. `./utiliser-base-examen.ps1 -SansDeploiement` vérifie seulement la partie .NET. Le menu ERP reste volontairement en Java tant que le parcours facture/caisse et l'authentification ne sont pas portés ; voir `FONCTIONNEMENT_CINEMA_DOTNET.md`, section « Vérification du script et du rendu ».

```powershell
dotnet build arbiochem-dotnet/Arbiochem.slnx
dotnet test arbiochem-dotnet/Arbiochem.slnx
```

Huit tests ont réussi le 2 décembre 2026 : quatre tests unitaires sans base couvrent les tarifs datés et les remises ; quatre tests avec Oracle couvrent configuration, chevauchement, réservation/double attribution/annulation et concurrence simultanée. Voir le guide détaillé.

La connexion Oracle C# au schéma `ARBIOCHEMSTANDARD` sur `XEPDB1` fonctionne maintenant via `127.0.0.1:1521` ; la page `/cinema` a affiché les séances, places, réservations et achats réels. Deux réservations concurrentes de la même place ont été testées : une seule a réussi. En revanche, la facture et la caisse C# ne sont pas encore portées ni validées. Ne pas déployer cette application comme remplacement du module Java.

La dépendance transitive vulnérable `System.Security.Cryptography.Pkcs 8.0.1` du pilote Oracle a été remplacée par `8.0.2`. La compilation passe maintenant sans avertissement.

## Reste à porter avant une démonstration complète

1. Vérifier le port APJ contre davantage de signatures et de comportements réels, notamment `ClassEtat` et mères-filles.
2. Finaliser/valider les CRUD de configuration, les tarifs, les remises et les réservations avec Oracle démarré.
3. Porter `Vente`, ses lignes, sa validation comptable, `MvtCaisse`, `LiaisonPaiement` et le lettrage utiles au cinéma, dans **une seule transaction** avec les billets.
4. Étendre le contrôleur et la vue Razor de consultation (`/cinema`) à la configuration et aux opérations métier, après intégration de l'authentification ERP. La consultation est actuellement limitée à la machine locale.
5. Tester en Oracle les doubles attributions, le rollback, la facture et l'encaissement ; ne pas se contenter de la compilation.
