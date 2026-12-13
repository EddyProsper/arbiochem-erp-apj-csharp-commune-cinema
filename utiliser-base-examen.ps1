param(
    [switch]$SansDeploiement,
    [switch]$SansTestsDotNet
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$racineProjet = $PSScriptRoot
$fichierProperties = Join-Path $racineProjet 'arbiochem-ejb\src\java\apj.properties'

if (-not (Test-Path -LiteralPath $fichierProperties)) {
    throw "Fichier introuvable : $fichierProperties"
}

$contenu = [System.IO.File]::ReadAllText($fichierProperties)

Write-Host 'Configuration active : ARBIOCHEMSTANDARD (base de référence/examen).' -ForegroundColor Yellow

# Le cinema .NET lit le meme schema Oracle que l'ERP Java.
$solutionDotNet = Join-Path $racineProjet 'arbiochem-dotnet\Arbiochem.slnx'
if (-not (Test-Path -LiteralPath $solutionDotNet)) {
    throw "Solution .NET introuvable : $solutionDotNet"
}
$dotnet = (Get-Command dotnet -ErrorAction Stop).Source
$identifiantOracle = [regex]::Match($contenu, '(?m)^apj\.connection\.user=(.+)$').Groups[1].Value.Trim()
$motDePasseOracle = [regex]::Match($contenu, '(?m)^apj\.connection\.password=(.+)$').Groups[1].Value.Trim()
if (-not $identifiantOracle -or -not $motDePasseOracle) {
    throw 'Identifiants Oracle absents de apj.properties.'
}
$env:APJ_ORACLE_CONNECTION = "User Id=$identifiantOracle;Password=$motDePasseOracle;Data Source=127.0.0.1:1521/XEPDB1;Pooling=false"
$projetWeb = Join-Path $racineProjet 'arbiochem-dotnet\Arbiochem.Web'
$ecouteAvantBuild = Get-NetTCPConnection -LocalPort 5281 -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
if ($ecouteAvantBuild) {
    $processusWeb = Get-CimInstance Win32_Process -Filter "ProcessId=$($ecouteAvantBuild.OwningProcess)"
    if (-not $processusWeb -or $processusWeb.Name -ne 'Arbiochem.Web.exe' -or
        -not $processusWeb.ExecutablePath.StartsWith($projetWeb, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Le port 5281 est utilisé par un autre programme. Arrêt manuel requis.'
    }
    Stop-Process -Id $processusWeb.ProcessId
    $limiteArretAvantBuild = (Get-Date).AddSeconds(15)
    while ((Get-NetTCPConnection -LocalPort 5281 -State Listen -ErrorAction SilentlyContinue) -and
        (Get-Date) -lt $limiteArretAvantBuild) { Start-Sleep -Milliseconds 500 }
    if (Get-NetTCPConnection -LocalPort 5281 -State Listen -ErrorAction SilentlyContinue) {
        throw 'Le service .NET ne s’est pas arrêté avant la compilation.'
    }
}
& $dotnet build $solutionDotNet --nologo
if ($LASTEXITCODE -ne 0) { throw "Compilation .NET echouee (code $LASTEXITCODE)." }
if (-not $SansTestsDotNet) {
    $env:CINEMA_FINANCE_INTEGRATION = '1'
    try {
        & $dotnet test $solutionDotNet --no-build --nologo
        if ($LASTEXITCODE -ne 0) { throw "Tests .NET echoues (code $LASTEXITCODE)." }
    } finally {
        Remove-Item Env:CINEMA_FINANCE_INTEGRATION -ErrorAction SilentlyContinue
    }
}

if ($SansDeploiement) {
    Write-Host 'Déploiement ignoré à la demande.'
    exit 0
}

$jdk = 'C:\Dev\jdk8u504-b01'
$ant = 'C:\Dev\apache-ant-1.10.18\bin\ant.bat'
$tomcat = 'C:\Dev\apache-tomcat-9.0.122'

foreach ($chemin in @($jdk, $ant, $tomcat)) {
    if (-not (Test-Path -LiteralPath $chemin)) {
        throw "Outil requis introuvable : $chemin"
    }
}

$env:JAVA_HOME = $jdk
$env:CATALINA_HOME = $tomcat
$env:CATALINA_BASE = $tomcat
$env:Path = "$jdk\bin;C:\Dev\apache-ant-1.10.18\bin;$env:Path"
$secretCinema = New-Object byte[] 32
$generateurCinema = [System.Security.Cryptography.RandomNumberGenerator]::Create()
try { $generateurCinema.GetBytes($secretCinema) } finally { $generateurCinema.Dispose() }
$env:CINEMA_SSO_SECRET = ([BitConverter]::ToString($secretCinema)).Replace('-', '')

Push-Location $racineProjet
try {
    & $ant -f build-tomcat.xml "-Dtomcat.dir=$tomcat" "-Ddeploy.dir=$tomcat\webapps" deploy
    if ($LASTEXITCODE -ne 0) {
        throw "Le déploiement Ant a échoué (code $LASTEXITCODE)."
    }
}
finally {
    Pop-Location
}

$sqlplus = (Get-Command sqlplus -ErrorAction Stop).Source
$menuSql = Join-Path $racineProjet 'sql\2026-12-02-cinema-dotnet-menu.sql'
if (-not (Test-Path -LiteralPath $menuSql)) { throw "Script de menu introuvable : $menuSql" }
$connexionSql = "connect $identifiantOracle/`"$motDePasseOracle`"@127.0.0.1:1521/XEPDB1"
$commandeSql = $connexionSql + [Environment]::NewLine + '@"' + $menuSql + '"' + [Environment]::NewLine + 'exit'
$commandeSql | & $sqlplus -s /nolog | Out-Host
if ($LASTEXITCODE -ne 0) { throw 'Mise a jour du menu cinema echouee.' }
$menuCommuneSql = Join-Path $racineProjet 'sql\2026-12-13-commune-menu.sql'
$commandeCommuneSql = $connexionSql + [Environment]::NewLine + '@"' + $menuCommuneSql + '"' + [Environment]::NewLine + 'exit'
$commandeCommuneSql | & $sqlplus -s /nolog | Out-Host
if ($LASTEXITCODE -ne 0) { throw 'Mise a jour du menu commune echouee.' }

Write-Host 'Redémarrage de Tomcat pour appliquer la connexion Oracle...'
$arretTomcat = Join-Path $tomcat 'bin\shutdown.bat'
$demarrageTomcat = Join-Path $tomcat 'bin\startup.bat'

if (Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue) {
    & $arretTomcat 2>&1 | Out-Host
    $limiteArret = (Get-Date).AddSeconds(30)
    while ((Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue) -and (Get-Date) -lt $limiteArret) {
        Start-Sleep -Seconds 1
    }
    if (Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue) {
        throw 'Tomcat ne s''est pas arrêté dans le délai prévu.'
    }
}

Start-Process -FilePath $demarrageTomcat -WindowStyle Hidden
$portDotNet = 5281
$projetWeb = Join-Path $racineProjet 'arbiochem-dotnet\Arbiochem.Web'
$ecoute = Get-NetTCPConnection -LocalPort $portDotNet -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
if ($ecoute) {
    $ancien = Get-CimInstance Win32_Process -Filter "ProcessId=$($ecoute.OwningProcess)"
    if (-not $ancien -or $ancien.Name -ne 'Arbiochem.Web.exe' -or
        -not $ancien.ExecutablePath.StartsWith($projetWeb, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Le port $portDotNet est occupe par un autre programme. Arret manuel requis."
    }
    Stop-Process -Id $ancien.ProcessId
    $limiteArretNet = (Get-Date).AddSeconds(15)
    while ((Get-NetTCPConnection -LocalPort $portDotNet -State Listen -ErrorAction SilentlyContinue) -and (Get-Date) -lt $limiteArretNet) {
        Start-Sleep -Milliseconds 500
    }
}
Start-Process -FilePath $dotnet -ArgumentList @('run', '--project', "`"$projetWeb`"", '--no-build', '--urls', "http://127.0.0.1:$portDotNet") -WorkingDirectory $racineProjet -WindowStyle Hidden
$limiteDotNet = (Get-Date).AddSeconds(30)
while (-not (Get-NetTCPConnection -LocalPort $portDotNet -State Listen -ErrorAction SilentlyContinue) -and (Get-Date) -lt $limiteDotNet) {
    Start-Sleep -Seconds 1
}
if (-not (Get-NetTCPConnection -LocalPort $portDotNet -State Listen -ErrorAction SilentlyContinue)) {
    throw 'Le service cinema .NET n''a pas demarre dans le delai prevu.'
}
$reponseCinema = Invoke-WebRequest -Uri "http://localhost:$portDotNet/cinema/connexion" -UseBasicParsing -TimeoutSec 15
if ($reponseCinema.StatusCode -ne 200 -or $reponseCinema.Content -notmatch 'ERP Arbiochem') {
    throw 'Le service cinema .NET ne repond pas comme attendu.'
}
Write-Host "Cinema .NET integre au menu ERP, service local : http://localhost:$portDotNet/cinema" -ForegroundColor Green
Write-Host 'Commune .NET accessible depuis le menu ERP, sans seconde connexion.' -ForegroundColor Green
$limiteDemarrage = (Get-Date).AddSeconds(45)
while (-not (Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue) -and (Get-Date) -lt $limiteDemarrage) {
    Start-Sleep -Seconds 1
}
if (-not (Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue)) {
    throw 'Tomcat n''a pas démarré dans le délai prévu.'
}

Write-Host 'Application déployée sur la base de référence/examen.' -ForegroundColor Green
