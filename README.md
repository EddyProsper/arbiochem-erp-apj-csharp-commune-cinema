# Arbiochem — ERP Java APJ et modules .NET

Ce dépôt contient l'ERP Java EE Arbiochem, le port C# du framework APJ et les modules Cinéma et Commune en ASP.NET Core MVC/Razor. Les deux applications utilisent le même schéma Oracle.

## Structure

- `arbiochem-ejb/` : classes métier Java/APJ.
- `arbiochem-war/` : interface ERP JSP et entrée de menu des modules .NET.
- `arbiochem-dotnet/APJ.Core/`, `APJ.Core2/` : bibliothèques APJ C#.
- `arbiochem-dotnet/Arbiochem.Cinema/` et `Arbiochem.Commune/` : règles métier .NET.
- `arbiochem-dotnet/Arbiochem.Web/` : pages Razor et contrôleurs.
- `sql/` : schémas, migrations et jeux de démonstration.

Consultez [le guide Commune](arbiochem-dotnet/COMMUNE_APJ_CSHARP.md) et [le guide Cinéma](arbiochem-dotnet/FONCTIONNEMENT_CINEMA_DOTNET.md) pour les parcours et les règles métier.

## Configuration locale

1. Copiez `arbiochem-ejb/src/java/apj.properties.example` vers `apj.properties` et renseignez votre connexion Oracle. Le fichier réel est ignoré par Git.
2. Configurez Oracle XE et les outils Java/.NET requis dans votre environnement.
3. Sur le poste de démonstration Windows, lancez `demarrer-commune.ps1` ou `utiliser-base-examen.ps1` pour compiler, déployer et démarrer l'ERP et .NET avec un secret SSO commun.
4. Connectez-vous à l'ERP sur `http://localhost:8080/arbiochem`, puis ouvrez **Commune** ou **Cinéma** depuis son menu. Les pages .NET restent locales ; le menu transmet l'identité signée.

Pour les fonctions facultatives, définissez `GEMINI_API_KEY`, `RAPPORT_MAIL_USER`, `RAPPORT_MAIL_PASSWORD` et `PHONE_MANAGER` dans l'environnement. Aucun secret ni export de base n'est inclus dans ce dépôt public.

## Vérification

`dotnet test arbiochem-dotnet/Arbiochem.slnx` exécute les tests unitaires. Les tests Oracle nécessitent `APJ_ORACLE_CONNECTION` et les variables d'activation documentées dans les tests. Le build Java se fait avec `build-tomcat.xml` et les dépendances locales du projet.
