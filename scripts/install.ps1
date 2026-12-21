[CmdletBinding()]
param([string]$Root = (Join-Path $env:USERPROFILE "bedrock-network"))
$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
$Root = [IO.Path]::GetFullPath($Root)
function Write-Utf8NoBom([string]$Path, [string]$Content) {
    [IO.Directory]::CreateDirectory((Split-Path -Parent $Path)) | Out-Null
    [IO.File]::WriteAllText($Path, $Content, (New-Object System.Text.UTF8Encoding($false)))
}
function Download-Verified([string]$Url, [string]$Path, [string]$Sha256) {
    Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $Path
    $actual = (Get-FileHash -Algorithm SHA256 -Path $Path).Hash.ToLowerInvariant()
    if ($actual -ne $Sha256.ToLowerInvariant()) { throw "SHA-256 mismatch for $Path. Expected $Sha256, got $actual" }
}
function Require-Java {
    if (-not (Get-Command java.exe -ErrorAction SilentlyContinue)) { throw "Java 17+ is required for WaterdogPE." }
    $versionText = (& java.exe -version 2>&1 | Out-String)
    $match = [regex]::Match($versionText, 'version "([0-9]+)')
    if (-not $match.Success -or [int]$match.Groups[1].Value -lt 17) { throw "WaterdogPE requires Java 17 or newer. Detected: $versionText" }
}
function Install-Backend([string]$Name, [int]$Port, [string]$Motd, [int]$GameMode, [int]$Difficulty) {
    $node = Join-Path $Root $Name
    [IO.Directory]::CreateDirectory($node) | Out-Null
    $phpZip = Join-Path $env:TEMP "PHP-8.4-Windows-x64-PM5.zip"
    Download-Verified "https://github.com/axolotl-pm/PHP-Binaries/releases/download/pm5-php-8.4-latest/PHP-8.4-Windows-x64-PM5.zip" $phpZip "10d0a994b618282682aeeb3e15d4c8d4207910a9c9430e8e33de9e8726799d3a"
    Expand-Archive -LiteralPath $phpZip -DestinationPath $node -Force
    $expectedPhp = Join-Path $node "bin\php\php.exe"
    if (-not (Test-Path $expectedPhp)) {
        $found = Get-ChildItem -Path $node -Filter php.exe -File -Recurse | Select-Object -First 1
        if (-not $found) { throw "PHP archive for $Name did not contain php.exe." }
        $phpFolder = Split-Path -Parent $found.FullName
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $expectedPhp) | Out-Null
        Copy-Item -Path (Join-Path $phpFolder "*") -Destination (Split-Path -Parent $expectedPhp) -Recurse -Force
    }
    if (-not (Test-Path $expectedPhp)) { throw "Could not install PHP at $expectedPhp." }
    & $expectedPhp -v | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Bundled PHP did not start in $Name." }
    Download-Verified "https://github.com/axolotl-pm/PocketMine-MP/releases/download/5.53.0/PocketMine-MP.phar" (Join-Path $node "PocketMine-MP.phar") "b10e85ef153927a1170aad5aedc224b754a0eda07fad15f9aaed0f3bd33e4b36"
    Download-Verified "https://github.com/axolotl-pm/PocketMine-MP/releases/download/5.53.0/start.cmd" (Join-Path $node "start.cmd") "62c8dae748d16cd8e6b1cc1f9cb2ff531670ee52e2bf9abadfe87a870924231c"
    Download-Verified "https://github.com/axolotl-pm/PocketMine-MP/releases/download/5.53.0/start.ps1" (Join-Path $node "start.ps1") "be9671fb8fd24808eeac6f785a0e26ec07653f09003b04449b980a7b2668a90f"
    $plugins = Join-Path $node "plugins"
    New-Item -ItemType Directory -Force -Path $plugins | Out-Null
    $phar = Join-Path $plugins "NetworkSuite.phar"
    & $expectedPhp -d phar.readonly=0 (Join-Path $RepoRoot "scripts\build-phar.php") (Join-Path $RepoRoot "plugins-src\NetworkSuite") $phar
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $phar)) { throw "NetworkSuite PHAR build failed for $Name." }
    $properties = @"
# Backend is intentionally loopback-only; connect through WaterdogPE.
motd=$Motd
server-port=$Port
server-ip=127.0.0.1
level-name=world
max-players=60
white-list=false
announce-player-achievements=false
spawn-protection=0
gamemode=$GameMode
force-gamemode=true
difficulty=$Difficulty
view-distance=8
tick-distance=4
player-idle-timeout=0
max-threads=4
enable-query=false
enable-ipv6=false
xbox-auth=false
allow-flight=false
"@
    Write-Utf8NoBom (Join-Path $node "server.properties") $properties
    $config = if ($Name -eq "lobby") { Get-Content -Raw (Join-Path $RepoRoot "config\lobby\network-suite.yml") } else { Get-Content -Raw (Join-Path $RepoRoot "config\roleplay\network-suite.yml") }
    $sharedNetworkDir = (Join-Path $Root "shared-data\NetworkSuite").Replace("\", "/")
    $config = $config.Replace("__SHARED_NETWORK_DATA__", $sharedNetworkDir)
    Write-Utf8NoBom (Join-Path $node "plugin_data\NetworkSuite\config.yml") $config
    Download-Verified "https://plugins.vanillamine.com/get/WDPEPMTransfer" (Join-Path $plugins "WDPEPMTransfer.phar") "256490f35d01930ce7a0c2f71e736de3fa00684c3ee9358fbc9df61315f128d1"
    Download-Verified "https://github.com/IvanCraft623/RankSystem/releases/download/1.2.2/RankSystem.phar" (Join-Path $plugins "RankSystem.phar") "125e1abb3399bbce902f3cfa38c2288b4d9615a79651657a3d6d7cff7307c293"
    Download-Verified "https://plugins.vanillamine.com/get/ScoreHud" (Join-Path $plugins "ScoreHud.phar") "95e9a27f80936b4c7a2d52b30338038cddb882e2496d2f526acf10ae9f13c6f5"
    Download-Verified "https://plugins.vanillamine.com/get/BadWordBlocker" (Join-Path $plugins "BadWordBlocker.phar") "33147786d00439a1af3de625b55616a4872c80ceda7a547a4958899d21d3a047"
    Download-Verified "https://plugins.vanillamine.com/get/BanSystem" (Join-Path $plugins "BanSystem.phar") "c4e76f84fda1f6a84f8acb4cc5fbd41753a02dc8ad4680e9a0e4cb02e270bd91"
    Download-Verified "https://plugins.vanillamine.com/get/FloatingText" (Join-Path $plugins "FloatingText.phar") "6fa940fbd1a262fe35d0817b5d2c248dd83aff1a18c420169f295830d37eaacb"
    if ($Name -eq "roleplay") {
        Download-Verified "https://plugins.vanillamine.com/get/MultiWorld" (Join-Path $plugins "MultiWorld.phar") "6292a9fb112474a3a1b86ae2146dc63532dad9b2d89a0e31a2d2d19b3cc993e7"
        Download-Verified "https://plugins.vanillamine.com/get/ClaimAndProtect" (Join-Path $plugins "ClaimAndProtect.phar") "12ab64d02827c1484508e450ea21b83643b6168110f6316a0a98c4a07fabc812"
    }
}

function Prepare-PluginConfigs([string]$Name) {
    $data = Join-Path (Join-Path $Root $Name) "plugin_data"
    $shared = Join-Path $Root "shared-data"
    [IO.Directory]::CreateDirectory((Join-Path $shared "NetworkSuite")) | Out-Null
    $rankData = Join-Path $data "RankSystem"
    $scoreData = Join-Path $data "ScoreHud"
    $badWordData = Join-Path $data "BadWordBlocker"
    $banData = Join-Path $data "BanSystem"
    foreach ($directory in @($rankData, $scoreData, $badWordData, $banData)) {
        [IO.Directory]::CreateDirectory($directory) | Out-Null
    }

    $rankConfig = Get-Content -Raw (Join-Path $RepoRoot "config\plugins\RankSystem\config.yml")
    $rankDb = (Join-Path $shared "RankSystem.db").Replace("\", "/")
    $rankConfig = $rankConfig.Replace("__SHARED_RANK_DB__", $rankDb)
    Write-Utf8NoBom (Join-Path $rankData "config.yml") $rankConfig
    Copy-Item (Join-Path $RepoRoot "config\plugins\RankSystem\ranks.yml") (Join-Path $rankData "ranks.yml") -Force

    Copy-Item (Join-Path $RepoRoot "config\plugins\ScoreHud\config.yml") (Join-Path $scoreData "config.yml") -Force
    $boardFile = if ($Name -eq "lobby") { "scorehud-lobby.yml" } else { "scorehud-roleplay.yml" }
    Copy-Item (Join-Path (Join-Path $RepoRoot "config\plugins\ScoreHud") $boardFile) (Join-Path $scoreData "scorehud.yml") -Force

    Copy-Item (Join-Path $RepoRoot "config\plugins\BadWordBlocker\config.yml") (Join-Path $badWordData "config.yml") -Force
    Copy-Item (Join-Path $RepoRoot "config\plugins\BanSystem\config.yml") (Join-Path $banData "config.yml") -Force
    Copy-Item (Join-Path $RepoRoot "config\plugins\BanSystem\ids.json") (Join-Path $banData "ids.json") -Force

    if ($Name -eq "roleplay") {
        $claimData = Join-Path $data "ClaimAndProtect"
        [IO.Directory]::CreateDirectory($claimData) | Out-Null
        Copy-Item (Join-Path $RepoRoot "config\plugins\ClaimAndProtect\config.yml") (Join-Path $claimData "config.yml") -Force
    }
}

function Initialize-Backend([string]$Name) {
    $node = Join-Path $Root $Name
    $php = Join-Path $node "bin\php\php.exe"
    if (-not (Test-Path -LiteralPath $php -PathType Leaf)) {
        $found = Get-ChildItem -Path $node -Filter php.exe -File -Recurse | Select-Object -First 1
        if (-not $found) { throw "Could not find bundled PHP for $Name." }
        $php = $found.FullName
    }
    $log = Join-Path $node "bootstrap.log"
    $errorLog = Join-Path $node "bootstrap-error.log"
    $command = 'echo stop | "' + $php + '" "PocketMine-MP.phar" --no-wizard'
    Write-Host "Generating $Name PocketMine config and initial world..."
    Start-Process -FilePath "cmd.exe" -ArgumentList @("/d", "/c", $command) -WorkingDirectory $node -Wait -PassThru -RedirectStandardOutput $log -RedirectStandardError $errorLog | Out-Null
    $output = if (Test-Path -LiteralPath $log) { [IO.File]::ReadAllText($log) } else { "" }
    if (-not (Test-Path -LiteralPath (Join-Path $node "pocketmine.yml")) -or $output -notmatch 'Done \(') {
        $errors = if (Test-Path -LiteralPath $errorLog) { [IO.File]::ReadAllText($errorLog) } else { "" }
        throw ("PocketMine bootstrap failed for " + $Name + ". Output: " + $output + [Environment]::NewLine + "Errors: " + $errors)
    }
    Remove-Item -LiteralPath $log, $errorLog -Force -ErrorAction SilentlyContinue
}

Require-Java
[IO.Directory]::CreateDirectory($Root) | Out-Null
Write-Host "Installing API 5-compatible PocketMine backends (Axolotl-PM 5.53.0) ..."
Install-Backend "lobby" 19133 "Bedrock Network | Lobby" 2 0
Install-Backend "roleplay" 19134 "Bedrock Network | Roleplay" 0 1

# ClaimAndProtect requires the SimplePacketHandler virion. Inject it into the
# released plugin PHAR so production servers do not need a dev-only virion loader.
$virionDir = Join-Path $Root "virions"
[IO.Directory]::CreateDirectory($virionDir) | Out-Null
$virionPath = Join-Path $virionDir "SimplePacketHandler.phar"
Download-Verified "https://github.com/Muqsit/SimplePacketHandler/releases/download/0.1.6/SimplePacketHandler_dev-32.phar" $virionPath "72e063235dc3c29c977d16b1ea8677813baa1d42bbce1fe8ec3b3107a9f60f70"
$roleplayPhp = Join-Path $Root "roleplay\bin\php\php.exe"
if (-not (Test-Path -LiteralPath $roleplayPhp -PathType Leaf)) {
    $foundPhp = Get-ChildItem -Path (Join-Path $Root "roleplay") -Filter php.exe -File -Recurse | Select-Object -First 1
    if (-not $foundPhp) { throw "Could not locate Roleplay bundled PHP for SimplePacketHandler injection." }
    $roleplayPhp = $foundPhp.FullName
}
$claimPlugin = Join-Path $Root "roleplay\plugins\ClaimAndProtect.phar"
& $roleplayPhp -d phar.readonly=0 $virionPath $claimPlugin
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $claimPlugin -PathType Leaf)) {
    throw "Failed to inject the SimplePacketHandler virion into ClaimAndProtect."
}
Remove-Item -LiteralPath $virionDir -Recurse -Force

Prepare-PluginConfigs "lobby"
Prepare-PluginConfigs "roleplay"
Initialize-Backend "lobby"
Initialize-Backend "roleplay"
$proxyDir = Join-Path $Root "proxy"
New-Item -ItemType Directory -Force -Path $proxyDir | Out-Null
$release = Invoke-RestMethod -Uri "https://api.github.com/repos/WaterdogPE/WaterdogPE/releases/latest"
$asset = $release.assets | Where-Object { $_.name -eq "Waterdog.jar" } | Select-Object -First 1
if (-not $asset -or -not $asset.digest -or -not $asset.digest.StartsWith("sha256:")) { throw "Latest WaterdogPE release did not publish a SHA-256 digest." }
Download-Verified $asset.browser_download_url (Join-Path $proxyDir "Waterdog.jar") ($asset.digest -replace "^sha256:","")
Copy-Item (Join-Path $RepoRoot "config\waterdog\config.yml") (Join-Path $proxyDir "config.yml") -Force
$proxyCmd = @'
@echo off
cd /d %~dp0
java -Xms512M -Xmx2G -Dio.netty.tryReflectionSetAccessible=true --add-opens java.base/jdk.internal.misc=ALL-UNNAMED -jar Waterdog.jar
pause
'@
Write-Utf8NoBom (Join-Path $proxyDir "start.cmd") $proxyCmd
$scriptsDir = Join-Path $Root "scripts"
New-Item -ItemType Directory -Force -Path $scriptsDir | Out-Null
Copy-Item (Join-Path $PSScriptRoot "start-network.ps1") $scriptsDir -Force
Copy-Item (Join-Path $PSScriptRoot "set-xbox-auth.ps1") $scriptsDir -Force
Copy-Item (Join-Path $PSScriptRoot "configure-nethernet-ip.ps1") $scriptsDir -Force
& (Join-Path $scriptsDir "set-xbox-auth.ps1") -Root $Root
$startHere = @"
BEDROCK NETWORK - WINDOWS VPS
=============================
1) Install Microsoft Visual C++ 2015-2022 Redistributable (x64) if needed.
2) Start: powershell -ExecutionPolicy Bypass -File "$Root\scripts\start-network.ps1" -Root "$Root"
3) Public firewall ports: TCP 19132, UDP 19132 and UDP 19135. Keep UDP 19133/19134 private.
4) Xbox Live auth is OFF by default. Enable with:
   powershell -ExecutionPolicy Bypass -File "$Root\scripts\set-xbox-auth.ps1" -Root "$Root" -Enabled
   Disable again by omitting -Enabled.
5) Connect Bedrock clients to the VPS public IP on port 19132.
PocketMine worlds and default config files are generated during installation.
Stop each server cleanly by typing stop in its console window.
Offline mode cannot verify ownership of a Gamertag before first registration.
"@
Write-Utf8NoBom (Join-Path $Root "START-HERE-WINDOWS.txt") $startHere
Write-Host ""
Write-Host "Windows server pack installed in: $Root"
Write-Host ("Start the network using the scripts folder: " + (Join-Path $Root "scripts\start-network.ps1"))
