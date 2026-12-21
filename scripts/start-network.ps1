[CmdletBinding()]
param([string]$Root = (Join-Path $env:USERPROFILE "bedrock-network"))
$ErrorActionPreference = "Stop"
$Root = [IO.Path]::GetFullPath($Root)

foreach ($relative in @("lobby\start.ps1", "roleplay\start.ps1", "proxy\Waterdog.jar", "proxy\config.yml")) {
    $path = Join-Path $Root $relative
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing runtime file: $path. Run install.ps1 first." }
}

$bundledJava = Join-Path $Root "tools\java\bin\java.exe"
if (Test-Path -LiteralPath $bundledJava -PathType Leaf) {
    $javaExe = $bundledJava
    Write-Host "Using the bundled Temurin Java runtime."
} else {
    $javaCommand = Get-Command java.exe -ErrorAction Stop
    $javaExe = $javaCommand.Source
    Write-Host "Using the system Java runtime."
}
$javaText = (& $javaExe -version 2>&1 | Out-String)
$javaMatch = [regex]::Match($javaText, 'version "([0-9]+)')
if (-not $javaMatch.Success -or [int]$javaMatch.Groups[1].Value -lt 17) {
    throw "WaterdogPE requires Java 17 or newer. Detected: $javaText"
}

$ipScript = Join-Path $Root "scripts\configure-nethernet-ip.ps1"
if (Test-Path -LiteralPath $ipScript) { & $ipScript -Root $Root }

function Start-ServerConsole([string]$Directory, [string]$Command) {
    $arguments = '-NoExit -ExecutionPolicy Bypass -Command "' + $Command + '"'
    Start-Process -FilePath "powershell.exe" -WorkingDirectory $Directory -ArgumentList $arguments | Out-Null
}
function Wait-UdpPort([int]$Port, [int]$TimeoutSeconds = 180) {
    for ($i = 0; $i -lt $TimeoutSeconds; $i++) {
        try {
            $endpoint = Get-NetUDPEndpoint -LocalPort $Port -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($endpoint) { return }
        } catch {
            Write-Warning "Cannot inspect UDP/$Port; continuing after a short delay."
            Start-Sleep -Seconds 20
            return
        }
        Start-Sleep -Seconds 1
    }
    throw "Backend did not bind UDP/$Port within $TimeoutSeconds seconds. Check its console."
}
foreach ($port in @(19133, 19134)) {
    $busy = Get-NetUDPEndpoint -LocalPort $port -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($busy) { throw "UDP/$port is already in use. Stop the previous backend first." }
}

Write-Host "Starting Lobby backend..."
Start-ServerConsole (Join-Path $Root "lobby") "& '.\start.ps1' --no-wizard"
Wait-UdpPort 19133
Write-Host "Starting Roleplay backend..."
Start-ServerConsole (Join-Path $Root "roleplay") "& '.\start.ps1' --no-wizard"
Wait-UdpPort 19134
Write-Host "Starting WaterdogPE proxy..."
$javaExeLiteral = "'" + $javaExe.Replace("'", "''") + "'"
$proxyCommand = "& $javaExeLiteral -Xms512M -Xmx2G -Dio.netty.tryReflectionSetAccessible=true --add-opens java.base/jdk.internal.misc=ALL-UNNAMED -jar Waterdog.jar"
Start-ServerConsole (Join-Path $Root "proxy") $proxyCommand
Write-Host "All three server consoles have been launched."
Write-Host "Public ports: TCP/UDP 19132 and UDP 19135. Keep UDP 19133/19134 private."
Write-Host "Stop each PocketMine console with the stop command before stopping WaterdogPE."
