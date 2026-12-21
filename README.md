# Bedrock Network — API 5-compatible PocketMine + WaterdogPE

A multi-server Bedrock network with two PocketMine API 5-compatible backends and a WaterdogPE proxy. The repository includes an English custom plugin, Lobby login, Roleplay features, network configuration, checksum-verified runtime downloads, installer, self-contained startup scripts, and GitHub Actions packaging workflow. This is a runnable server project, not a rank-only config.

## Runtime versions

- Server core: Axolotl-PM 5.53.0, an API 5-compatible maintained continuation of PocketMine-MP.
- Target Bedrock client: 1.26.70 (release 5.53.0 published 9 December 2026).
- Runtime: PHP 8.4 build packaged for PM5, downloaded from the matching Axolotl-PM PHP release.
- Proxy: latest WaterdogPE release, with its GitHub release SHA-256 digest verified during installation.
- Transport: Waterdog dual-stack RakNet + NetherNet. NetherNet is enabled for Bedrock 1.26.60+ clients.

The original PocketMine-MP upstream was archived in July 2026 and its last official release predates current Bedrock clients. This installer therefore does not use the retired get.pmmp.io version API. It pins Axolotl-PM runtime assets and validates their SHA-256 hashes before use.

**Client compatibility note:** Minecraft Bedrock 26.71 was released as a hotfix after the server's 1.26.70 target. This source package has not been tested with a real 26.71 client in this environment. Test with your intended client build before opening the public server; use a newer Axolotl-PM release if one is needed for a future protocol update.

## Included services

| Component | Purpose |
|---|---|
| WaterdogPE | Public Bedrock proxy, Lobby-first route and transfer between backends |
| Lobby backend | Login/register forms, authentication timeout, lobby menu and protected spawn area |
| Roleplay backend | Local chat, RP actions, scene descriptions, dice, balance, payments, jobs and rules |
| NetworkSuite | Custom API 5 plugin implementing authentication, Lobby menu, economy, jobs, chat and routing |
| WDPEPMTransfer | Backend-to-backend transfer plugin on both PocketMine nodes |
| MultiWorld | Additional world management on Roleplay |

## Network and firewall

The public client connection uses WaterdogPE:

| Protocol | Port | Purpose |
|---|---:|---|
| TCP | 19132 | NetherNet signaling |
| UDP | 19132 | RakNet compatibility for clients using the legacy transport |
| UDP | 19135 | NetherNet media transport |

Only these three proxy ports should be public. Lobby and Roleplay bind to 127.0.0.1 on UDP/19133 and UDP/19134; never expose or forward those backend ports to the internet.

The Waterdog configuration in this repository uses the current NetherNet keys: nethernet.enabled, nethernet.signaling_mode, nethernet.signaling_port and nethernet.udp_port. The launch scripts try to detect the public address and populate nethernet.advertise_addresses. For NAT or providers with a non-routable interface, set the reachable public address manually.

Linux:
    PUBLIC_IP=198.51.100.10 bash "$HOME/bedrock-network/scripts/configure-nethernet-ip.sh" "$HOME/bedrock-network"

Windows:
    powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\bedrock-network\scripts\configure-nethernet-ip.ps1" -Root "$env:USERPROFILE\bedrock-network" -PublicIP 198.51.100.10

For NAT or a provider that filters UDP, configure the provider's port-forwarding/firewall rules for UDP/19135 as well. If the public IP changes, rerun the configuration script or restart the network launcher.

## Xbox Live authentication — OFF by default

The proxy ships with online_mode set to false, as requested.

Enable on Linux:
    bash "$HOME/bedrock-network/scripts/set-xbox-auth.sh" "$HOME/bedrock-network" true

Disable on Linux:
    bash "$HOME/bedrock-network/scripts/set-xbox-auth.sh" "$HOME/bedrock-network" false

Enable on Windows:
    powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\bedrock-network\scripts\set-xbox-auth.ps1" -Root "$env:USERPROFILE\bedrock-network" -Enabled

Disable on Windows by running the same command without the -Enabled switch. Restart WaterdogPE after changing the setting.

Both PocketMine backends always use xbox-auth=false and player.verify-xuid=false for Waterdog downstream forwarding. The toggle changes Xbox authentication at the proxy, not at the backend.

**Security warning:** WaterdogPE offline mode cannot verify that a connecting player owns the supplied Bedrock username/Gamertag. Password login protects an account after registration, but cannot prove who owns a name before its first registration. An attacker may claim an unused name first. Use a strong unique password and enable Xbox Live authentication on a public production server where identity verification is required.

NetworkSuite stores password hashes with PHP password_hash(); it never stores plaintext passwords. Five failed password attempts create a persistent five-minute account lock. XUIDs are bound when an authenticated XUID is available; offline-created accounts can be bound following a successful password login after Xbox authentication is enabled.

## Requirements

### Linux x86_64 VPS
- Java 17 or newer for WaterdogPE
- Bash, curl, tar, unzip, Python 3, sha256sum, find and zip
- tmux for the three-process network session
- 4 GB RAM is a practical minimum; 6–8 GB is recommended for both backends and proxy

### Windows Server x64 VPS
- Windows Server x64 with PowerShell 5.1+
- Java 17 or newer for WaterdogPE
- Microsoft Visual C++ 2015–2022 Redistributable (x64) for the bundled PHP binary
- 4 GB RAM is a practical minimum; 6–8 GB is recommended for both backends and proxy

Allow enough disk space for the two PHP runtimes, server files, worlds, plugins and backups. Run the Linux service as an unprivileged user, not as root.

## Install from source

### Linux x86_64 VPS

    git clone https://github.com/thedeverfankhajo-bot/Config.git
    cd Config
    bash scripts/install.sh "$HOME/bedrock-network"
    bash "$HOME/bedrock-network/scripts/start-network.sh" "$HOME/bedrock-network"

The installer verifies SHA-256 digests for the PHP runtime, server PHAR, start script, WaterdogPE JAR and third-party plugins. It builds the NetworkSuite PHAR, installs both backends and the proxy, bootstraps the PocketMine configuration and initial worlds, and binds the backend listeners to loopback.

Attach to the tmux consoles:

    tmux attach -t bedrock-network

The tmux windows are Lobby, Roleplay and Proxy. Stop both PocketMine servers with the stop command before stopping WaterdogPE.

### Windows Server x64 VPS

Clone the repository, install Java 17+ and the Microsoft Visual C++ 2015–2022 Redistributable (x64), then run PowerShell from the repository directory:

    Set-ExecutionPolicy -Scope Process Bypass -Force
    .\scripts\install.ps1 -Root "$env:USERPROFILE\bedrock-network"
    powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\bedrock-network\scripts\start-network.ps1"

The installer verifies the Windows PHP runtime and server assets, builds the custom plugin for each backend, installs WaterdogPE and its transfer plugins, generates PocketMine configuration files and initial worlds, and prepares secure downstream settings. The launcher opens separate console windows for Lobby, Roleplay and Proxy. Stop each PocketMine console with the stop command before closing WaterdogPE.

## Player commands

### Lobby

- `/register` — create an account
- `/login` — log in
- `/menu` — open the Lobby menu
- `/rp` — transfer to Roleplay

### Roleplay

- `/hub` — return to Lobby
- `/rpme <text>` — roleplay action
- `/do <text>` — describe a scene
- `/roll [maximum]` — random dice roll (maximum 1,000)
- `/balance` — view balance
- `/pay <player> <amount>` — pay another online player
- `/jobs` — list implemented jobs
- `/job [miner|builder]` — view or select a job
- `/rules` — show roleplay rules
- `/setmoney <player> <amount>` — operator-only balance adjustment

Miner and Builder rewards are cooldown-limited to reduce block-spam farming. The economy is stored in the Roleplay plugin data directory and survives restarts. Other job types can be implemented later; only Miner and Builder currently have activity rewards.

The Lobby protects the spawn from PvP and other player damage, block breaking/placing, item dropping and block interaction. Unauthenticated users cannot move or chat until they register or log in.

## Worlds and maps

PocketMine generates a clean default world for each backend. MultiWorld is installed on Roleplay for creating and managing additional worlds. **No custom-built Lobby or Roleplay map is bundled** because no map was provided. Import your own licensed worlds or create them with MultiWorld.

PocketMine-compatible software is not the official Vanilla Bedrock Dedicated Server. Some Vanilla mechanics, such as full redstone behavior and complete mob AI, are not implemented.

## Downloadable server packages

The GitHub Actions workflow **Build downloadable Bedrock server pack** builds two complete runtime archives after pushes to main:

- **bedrock-network-linux-x64** — Linux x86_64 package.
- **bedrock-network-windows-x64** — Windows Server x64 package.

Open the repository Actions tab, select the latest successful workflow run, and download the artifact for your operating system. Each artifact contains the proxy, two PocketMine-compatible backend runtimes, plugins, configured network files, launch scripts and a SHA-256 checksum. Archive size depends on the upstream runtime releases and is reported by the workflow; it is not guessed or hard-coded. Actions artifacts are retained for 90 days.

## Backups

Stop both PocketMine servers cleanly before backing up:

- `lobby/worlds/`
- `roleplay/worlds/`
- `lobby/plugin_data/NetworkSuite/accounts.json`
- `roleplay/plugin_data/NetworkSuite/roleplay.json`
- `proxy/config.yml`

## Upstream references

- Axolotl-PM PocketMine-MP continuation: https://github.com/axolotl-pm/PocketMine-MP
- Axolotl-PM PHP binaries: https://github.com/axolotl-pm/PHP-Binaries
- WaterdogPE and NetherNet setup: https://docs.waterdog.dev/waterdogpe-setup/nethernet-configuration
- WaterdogPE startup: https://docs.waterdog.dev/waterdogpe-setup/starting-waterdog
- WaterdogPE proxy configuration: https://docs.waterdog.dev/waterdogpe-setup/proxy-configuration
- WDPEPMTransfer: https://plugins.vanillamine.com/p/WDPEPMTransfer
- MultiWorld: https://plugins.vanillamine.com/p/MultiWorld

## Validation status

GitHub Actions checks PHP syntax, builds the NetworkSuite PHAR, parses PowerShell scripts, and checks shell-script syntax. The package workflows install both runtime variants, bootstrap both PocketMine backends, verify the plugin files, test the Xbox Live toggle in both directions, check loopback-only backend settings, confirm the current WaterdogPE NetherNet configuration, and produce OS-specific ZIP artifacts with SHA-256 checksums. A successful CI/package run is not a real Bedrock client-play test; verify client protocol compatibility, NetherNet connectivity through your firewall/NAT, transfers, gameplay and DNS on the actual VPS before public launch.
