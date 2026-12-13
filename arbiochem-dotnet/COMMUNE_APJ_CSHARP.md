# Commune malgache — module APJ C#

État vérifié le 13 décembre 2026. Ce module est dans **la solution .NET existante** `Arbiochem.slnx`. Les pages et règles métier utilisent ASP.NET Core MVC/Razor directement à `/commune`. Le menu ERP Java effectue seulement une redirection signée vers .NET avec l'identité déjà connectée : aucun `cinema-dotnet.jsp`, iframe ni second formulaire de connexion. Le cinéma C# reste un projet distinct dans la même solution et partage Oracle.

## Démarrage

1. Oracle `XEPDB1` doit être disponible sur `127.0.0.1:1521` et `arbiochem-ejb/src/java/apj.properties` doit contenir le compte du schéma ERP.
2. Sur une base vierge pour ce module, exécuter dans l'ordre `sql/2026-12-13-commune-schema.sql`, `sql/2026-12-13-commune-produits.sql`, `sql/2026-12-13-commune-demo.sql`. Les deux scripts `commune-finance-upgrade*.sql` ne servent **que** si la première version du schéma communal a déjà été créée avant les colonnes financières ; ils ont déjà été appliqués sur la base de travail.
3. Dans PowerShell, à la racine du dépôt : `& .\demarrer-commune.ps1`. Sans secret SSO déjà présent, ce script lance `utiliser-base-examen.ps1`, qui compile et démarre Tomcat et .NET avec un secret commun. Ouvrir `http://localhost:8080/arbiochem`, se connecter à l'ERP puis cliquer **Commune** dans le menu. Aucun mot de passe supplémentaire n'est demandé.

Le script charge la connexion Oracle depuis `apj.properties` sans publier son mot de passe. Les tables communales, celles du cinéma et les tables financières ERP sont dans le même schéma `ARBIOCHEMSTANDARD`. L'entrée `MNDCOMMUNE` de `MENUDYNAMIQUE` est créée par `sql/2026-12-13-commune-menu.sql`. `commune-entree.jsp` vérifie la session ERP et signe `utilisateur|expiration|commune` ; `CommuneAuthController.Sso` contrôle signature et délai puis ouvre la session .NET. L'application .NET ne fait pas confiance à un simple paramètre `user` non signé.

## Fichiers principaux

| Rôle | Fichier |
| --- | --- |
| Projet et dépendances APJ | `Arbiochem.Commune/Arbiochem.Commune.csproj` |
| Mapping APJ des entités | `Arbiochem.Commune/Models/Entites.cs` |
| Métadonnées de formulaire APJ C# | `APJ.Core2/Affichage/PageInsert.cs` |
| Territoire, personnes, logements, déplacements et statistiques | `Arbiochem.Commune/Services/CommuneService.cs` |
| Naissance, mariage, divorce, décès | `Arbiochem.Commune/Services/CommuneEtatCivil.cs` |
| Tarifs, demandes, impositions et carte | `Arbiochem.Commune/Services/CommuneAdministration.cs` |
| ERP ventes, écritures, caisse et lettrage | `Arbiochem.Commune/Services/CommuneFinance.cs` |
| Fiches et document imprimable | `Arbiochem.Commune/Services/CommuneConsultation.cs` |
| Routes MVC et formulaires | `Arbiochem.Web/Controllers/CommuneController.cs`, `Views/Commune/Index.cshtml` |
| Transmission de la session ERP, sans nouvelle connexion | `arbiochem-war/web/pages/commune/commune-entree.jsp`, `Arbiochem.Web/Controllers/CommuneAuthController.cs` |
| Mise en page et carte | `Views/Shared/_CommuneLayout.cshtml`, `wwwroot/css/commune.css`, `Views/Commune/Carte.cshtml` |
| Fiches et impression | `Views/Commune/Personne.cshtml`, `Logement.cshtml`, `Document.cshtml` |
| Tests Oracle ciblés | `Arbiochem.Tests/CommuneOracleIntegrationTests.cs` |

`Arbiochem.Web/Program.cs` enregistre le service communal et le schéma de cookie `CommuneCookie`. `PageInsert<T>.GetFormu().GetChamp(...)` est l'analogue C# ciblé des métadonnées de formulaire JSP/APJ : il lit les propriétés mappées par réflexion et permet de définir leurs libellés dans Razor. La persistance reste assurée par les classes APJ C# et `CGenUtil`. Les autres fichiers de la solution et le cinéma restent disponibles.

## Relations essentielles

```text
COM_COMMUNE 1──n COM_FOKONTANY 1──n COM_LOGEMENT
COM_PERSONNE 1──n COM_RESIDENCE n──1 COM_LOGEMENT
COM_PERSONNE ── COM_FILIATION ── COM_PERSONNE
COM_PERSONNE ── COM_MARIAGE ── COM_PERSONNE
COM_DECL_NAISSANCE 1──0..1 COM_NAISSANCE ── COM_PERSONNE
COM_PERSONNE 1──0..1 COM_DECES
COM_TYPE_ACTE 1──n COM_DEMANDE_ACTE ── demandeur et concerné (COM_PERSONNE)
COM_LOGEMENT 1──n COM_IMPOSITION (une ligne par exercice)
COM_DEMANDE_ACTE ou COM_IMPOSITION ── COM_PAIEMENT
COM_DEMANDE_ACTE / COM_IMPOSITION ── VENTE ── VENTE_DETAILS
COM_PAIEMENT ── MOUVEMENTCAISSE ── LIAISONPAIEMENT ── VENTE
```

`COM_DEPLACEMENT` garde l'ancien et le nouveau logement ainsi que la date effective. Les écritures ERP utilisent `COMPTA_ECRITURE`, `COMPTA_SOUS_ECRITURE` et, au solde final, `COMPTA_LETTRAGE`. Les produits techniques `COM_ACTE` et `COM_HETRA` sont insérés dans `AS_INGREDIENTS` par le script produits.

## Règles à expliquer lors de la correction

- `CGenUtil.SaveAsync` enregistre les entités simples mappées par `ClassMAPTable`. Les opérations multi-tables utilisent `OracleUnitOfWork.ExecuteAsync`, qui valide ou annule la transaction complète.
- `ChangerResidence` clôt la période courante et crée une nouvelle `COM_RESIDENCE`, puis un `COM_DEPLACEMENT`. Le tableau de bord compte les périodes qui couvrent la date choisie, avec naissance et décès à cette date ; une personne extérieure sans résidence n'est pas comptée.
- `PreparerNaissance` crée seulement `COM_DECL_NAISSANCE`. `ConfirmerNaissance` crée l'enfant une fois, sa filiation, sa résidence et l'événement `COM_NAISSANCE`. Le bulletin est une demande séparée.
- `Marier` conserve les deux personnes, la date et la commune de célébration ; le déménagement ensemble est explicite. `Divorcer` termine le mariage actif sans effacer filiation ni historique. `Deceder` clôt la résidence et empêche un second décès.
- `DemanderActe` copie le tarif courant dans `TARIF_UNITAIRE` et `MONTANT`. Changer `COM_TYPE_ACTE.TARIF` ensuite ne modifie ni la demande ni la facture passée. Le demandeur peut être différent du concerné.
- `ValiderDemande` crée au plus une `VENTE` et son détail si le tarif est positif. Aucun encaissement n'est supposé à la création. `EncaisserDemande` peut recevoir plusieurs paiements jusqu'au solde ; `Delivrer` exige le règlement, sauf acte gratuit.
- `CreerImposition` fige logement, redevable, année et montant, avec une contrainte unique logement + année. `FacturerImposition` produit une vente ERP. Les paiements partiels sont tracés par `COM_PAIEMENT` et liés à la caisse ERP.
- Les recettes du tableau viennent uniquement des dates de `COM_PAIEMENT`, jamais de la somme des factures. Le compte de recette fiscale ERP utilisé pour la démonstration est **758** faute de compte fiscal dédié dans le plan existant ; à paramétrer avant un usage réel.
- La carte utilise Leaflet 1.9.4 et OpenStreetMap via CDN. L'accès à la carte et aux fiches exige le cookie communal, et la carte ne montre pas les noms des occupants. L'impression A4 est identifiée comme modèle académique.

## Parcours de démonstration

Connectez-vous à l'ERP Java et cliquez **Commune**. Le tableau du 15/11/2026 affiche Commune A = 10 habitants, F1 = 6 et F2 = 4. Ouvrez une fiche personne et une fiche logement, puis la carte. Préparez une naissance, vérifiez que la population reste identique, confirmez-la et actualisez la date de référence. Créez une demande avec un demandeur distinct, validez-la, encaissez-la en deux versements, puis ouvrez le document imprimable. Créez une imposition annuelle, facturez-la et encaissez 30 000 puis 50 000 Ar ; le reste doit être 40 000 Ar sur 120 000 Ar.

## Vérifications réellement effectuées

- Schéma, migration financière, produits et jeu de démonstration exécutés dans Oracle `ARBIOCHEMSTANDARD` / `XEPDB1`.
- `dotnet build arbiochem-dotnet/Arbiochem.slnx --no-restore` : compilation réussie, sans avertissement.
- Test Oracle de population initiale et de la carte : 10 habitants, F1 = 6, F2 = 4, quatre points.
- Test Oracle de demande : facture 3 000 Ar, second appel de facturation refusé, paiements 1 000 puis 2 000 Ar, reprise du même jeton sans double encaissement, document délivré, données de test supprimées ensuite.
- Test Oracle d'impôt : facture 120 000 Ar, second appel refusé, paiements 30 000 puis 50 000 Ar, payé 80 000 Ar et reste 40 000 Ar, données de test supprimées ensuite.
- Test Oracle d'état civil isolé : préparation puis confirmation d'une naissance (sans double enfant), mariage avec arrivée d'une personne extérieure, déplacement entre fokontany, décès sans doublon et population historique aux différentes dates ; les données temporaires sont supprimées ensuite.
- Test HTTP local : transfert d'identité signé vers `/commune` en 200, pages tableau/carte/fiche personne/fiche logement en 200. Sans session ERP, `commune-entree.jsp` redirige vers la connexion ERP. Le menu `MNDCOMMUNE` existe dans Oracle et la JSP est déployée dans Tomcat.
- Les 10 tests cinéma existants passent encore avec les tests communaux. Les onze scénarios du cahier des charges ne sont **pas tous** automatisés ni vérifiés de bout en bout dans le navigateur.

## Limites connues

Le tableau filtre par commune et période, mais ne propose pas encore un filtre de fokontany ni une série d'évolution quotidienne/mensuelle/annuelle. L'impression fournit le document administratif délivré ; les reçus de caisse et les récapitulatifs n'ont pas de gabarit dédié. La saisie de mariage extérieur suppose que les deux personnes existent déjà dans le registre ; il faut créer au préalable la fiche de la personne extérieure. Les opérations historiques doivent être saisies dans l'ordre chronologique pour une même personne. Les tuiles de la carte nécessitent un accès réseau au CDN et à OpenStreetMap.
