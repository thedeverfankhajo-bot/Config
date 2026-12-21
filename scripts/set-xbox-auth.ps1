[CmdletBinding()]
param(
    [string]$Root = (Join-Path $env:USERPROFILE "bedrock-network"),
    [switch]$Enabled
)
$ErrorActionPreference = "Stop"
$Root = [IO.Path]::GetFullPath($Root)
$mode = if ($Enabled.IsPresent) { "true" } else { "false" }
$utf8 = New-Object System.Text.UTF8Encoding($false)
$nl = [Environment]::NewLine

$proxyConfig = Join-Path $Root "proxy\config.yml"
if (-not (Test-Path -LiteralPath $proxyConfig -PathType Leaf)) { throw "Missing $proxyConfig. Run install.ps1 first." }
$text = [IO.File]::ReadAllText($proxyConfig)
$onlinePattern = [regex]::new('(?m)^online_mode\s*:\s*.*$')
if ($onlinePattern.IsMatch($text)) {
    $text = $onlinePattern.Replace($text, "online_mode: $mode", 1)
} else {
    $text = $text.TrimEnd() + $nl + "online_mode: $mode" + $nl
}
[IO.File]::WriteAllText($proxyConfig, $text, $utf8)

function Set-Property([string]$Path, [string]$Key, [string]$Value) {
    $content = [IO.File]::ReadAllText($Path)
    $pattern = '(?m)^' + [regex]::Escape($Key) + '=.*$'
    if ([regex]::IsMatch($content, $pattern)) {
        $content = [regex]::Replace($content, $pattern, ($Key + "=" + $Value), 1)
    } else {
        $content = $content.TrimEnd() + $nl + $Key + "=" + $Value + $nl
    }
    [IO.File]::WriteAllText($Path, $content, $utf8)
}

function Disable-XuidCheck([string]$Path) {
    $content = [IO.File]::ReadAllText($Path)
    $pattern = [regex]::new('(?m)^(\s*)verify-xuid\s*:\s*.*$')
    $match = $pattern.Match($content)
    if ($match.Success) {
        $replacement = $match.Groups[1].Value + "verify-xuid: false"
        $content = $pattern.Replace($content, $replacement, 1)
    } else {
        $player = [regex]::Match($content, '(?m)^(\s*)player\s*:\s*(?:#.*)?$')
        if ($player.Success) {
            $indent = $player.Groups[1].Value
            $insertAt = $player.Index + $player.Length
            $content = $content.Insert($insertAt, $nl + $indent + "  verify-xuid: false")
        } else {
            $content = $content.TrimEnd() + $nl + $nl + "player:" + $nl + "  verify-xuid: false" + $nl
        }
    }
    [IO.File]::WriteAllText($Path, $content, $utf8)
}

foreach ($node in @("lobby", "roleplay")) {
    $nodeDir = Join-Path $Root $node
    $properties = Join-Path $nodeDir "server.properties"
    $pocketmine = Join-Path $nodeDir "pocketmine.yml"
    if (-not (Test-Path -LiteralPath $properties -PathType Leaf)) { throw "Missing $properties. Run install.ps1 first." }
    if (-not (Test-Path -LiteralPath $pocketmine -PathType Leaf)) { throw "Missing $pocketmine. Start and stop the backend once first." }
    Set-Property $properties "xbox-auth" "false"
    Set-Property $properties "server-ip" "127.0.0.1"
    Set-Property $properties "enable-query" "false"
    Set-Property $properties "enable-ipv6" "false"
    Disable-XuidCheck $pocketmine
}

if ($Enabled.IsPresent) {
    Write-Host "Xbox Live authentication is ENABLED at WaterdogPE."
} else {
    Write-Host "Xbox Live authentication is DISABLED at WaterdogPE (default)."
    Write-Warning "Offline mode cannot verify Gamertag ownership before first account registration. Enable Xbox Live for public production when identity verification is required."
}
Write-Host "Backend Xbox auth remains disabled for Waterdog forwarding."
