[CmdletBinding()]
param(
    [string]$Root = (Join-Path $env:USERPROFILE "bedrock-network"),
    [string]$PublicIP = ""
)
$ErrorActionPreference = "Stop"
$Root = [IO.Path]::GetFullPath($Root)
$config = Join-Path $Root "proxy\config.yml"
if (-not (Test-Path -LiteralPath $config -PathType Leaf)) { throw "Missing $config. Run install.ps1 first." }

if ([string]::IsNullOrWhiteSpace($PublicIP)) {
    try {
        $PublicIP = (Invoke-RestMethod -Uri "https://api.ipify.org" -TimeoutSec 8).ToString().Trim()
    } catch {
        Write-Warning "Could not detect a public IP. Set -PublicIP or edit nethernet.advertise_addresses in $config."
        return
    }
}
$parsed = $null
if (-not [System.Net.IPAddress]::TryParse($PublicIP, [ref]$parsed)) {
    throw "PublicIP is not a valid IP address: $PublicIP"
}
$address = $parsed.ToString()
$nl = [Environment]::NewLine
$quote = [char]34
$text = [IO.File]::ReadAllText($config)
$pattern = [regex]::new('(?m)^  advertise_addresses:[^\r\n]*(?:\r?\n    - [^\r\n]*)*')
if (-not $pattern.IsMatch($text)) { throw "nethernet.advertise_addresses was not found in WaterdogPE configuration." }
$replacement = "  advertise_addresses:" + $nl + "    - " + $quote + $address + $quote + $nl
$text = $pattern.Replace($text, $replacement, 1)
[IO.File]::WriteAllText($config, $text, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "Configured WaterdogPE NetherNet advertised address: $address"
