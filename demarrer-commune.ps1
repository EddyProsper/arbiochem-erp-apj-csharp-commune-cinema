param(
    [string]$Url = 'http://127.0.0.1:5281'
)

$ErrorActionPreference = 'Stop'
$racine = $PSScriptRoot
$proprietes = Join-Path $racine 'arbiochem-ejb/src/java/apj.properties'
if (-not (Test-Path -LiteralPath $proprietes)) { throw "Configuration Oracle introuvable : $proprietes" }
$configuration = @{}
Get-Content -LiteralPath $proprietes | Where-Object { $_ -match '^apj\.connection\.' } | ForEach-Object {
    $cle, $valeur = $_ -split '=', 2
    $configuration[$cle] = $valeur
}
if (-not $configuration['apj.connection.user'] -or -not $configuration['apj.connection.password']) {
    throw 'Identifiants Oracle absents de apj.properties.'
}
if (-not $env:CINEMA_SSO_SECRET -or $env:CINEMA_SSO_SECRET.Length -lt 32) {
    Write-Host 'Démarrage intégré ERP + .NET pour ouvrir Commune sans seconde connexion.'
    & (Join-Path $racine 'utiliser-base-examen.ps1')
    Write-Host 'Connectez-vous à l’ERP puis cliquez sur Commune dans le menu.'
    return
}
$env:APJ_ORACLE_CONNECTION = "User Id=$($configuration['apj.connection.user']);Password=$($configuration['apj.connection.password']);Data Source=127.0.0.1:1521/XEPDB1"
Write-Host 'Ouvrez Commune depuis le menu de l’ERP déjà connecté.'
Write-Host 'Arrêt : Ctrl+C dans cette fenêtre.'
dotnet run --no-build --project (Join-Path $racine 'arbiochem-dotnet/Arbiochem.Web') --urls $Url
