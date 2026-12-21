# Bedrock Network — API 5-compatible PocketMine + WaterdogPE

A multi-server Bedrock network with two PocketMine API 5-compatible backends and a WaterdogPE proxy. The repository includes an English custom plugin, Lobby login, Roleplay features, network configuration, checksum-verified runtime downloads, installer, self-contained startup scripts, and GitHub Actions packaging workflow. This is a runnable server project, not a rank-only config.

## Runtime versions

- Server core: Axolotl-PM 5.53.0, an API 5-compatible maintained continuation of PocketMine-MP.
- Target Bedrock client: 1.26.70 (release 5.53.0 published 9 December 2026).
- Runtime: PHP 8.4 build packaged for PM5, downloaded from the matching Axolotl-PM PHP release.
- Proxy: pinned official WaterdogPE Snapshot Build (`latest` release asset), verified against a reviewed SHA-256 digest during installation. A changed upstream artifact fails closed until the pin is updated.
- Transport: Waterdog dual-stack RakNet + NetherNet. NetherNet is enabled for Bedrock 1.26.60+ clients.

The original PocketMine-MP upstream was archived in July 2026 and its last official release predates current Bedrock clients. This installer therefore does not use the retired get.pmmp.io version API. It pins Axolotl-PM runtime assets and validates their SHA-256 hashes before use.

**Client compatibility note:** Minecraft Bedrock 26.71 was released as a hotfix after the server's 1.26.70 target. This source package has not been tested with a real 26.71 client in this environment. Test with your intended client build before opening the public server; use a newer Axolotl-PM release if one is needed for a future protocol update.

## Included services

| Component | Installed on | Purpose |
|---|---|---|
| WaterdogPE | Proxy | Public Bedrock entry point, Lobby-first routing and backend transfer |
| NetworkSuite | Lobby + Roleplay | Login/register, protected Lobby, Roleplay, economy, jobs and network-wide sanctions |
| RankSystem 1.2.2 | Lobby + Roleplay | Inherited ranks, timed ranks, permissions and shared rank database |
| ScoreHud 8.0.0 | Lobby + Roleplay | Per-server Bedrock scoreboard and online/player/time tags |
| BadWordBlocker 2.0.4 | Lobby + Roleplay | Profanity, duplicate/spam, caps, address and sign filtering |
| BanSystem 3.2.0 | Lobby + Roleplay | Staff tools: freeze, spectate, vanish and local chat mute; its separate ban/mute/warn stores are disabled |
| FloatingText 1.0.0 | Lobby + Roleplay | Persistent hologram/floating text with player and online placeholders |
| WDPEPMTransfer 1.0.0 | Lobby + Roleplay | Backend-to-backend transfer commands |
| MultiWorld 2.1.2 | Roleplay | Additional world management and custom world generators |
| WorldGuardPlugin 3.0.2 | Roleplay | Admin-managed region protection for spawn/build/PvP/use flags and trusted members |

All eight third-party PHAR plugins, their versions, upstream projects, API ranges where published, licenses and SHA-256 pins are recorded in [config/plugins/manifest.yml](config/plugins/manifest.yml). The full provenance, per-backend scope, license notes and overlap policy are documented in [the plugin registry](docs/PLUGIN-REGISTRY.md). The custom NetworkSuite plugin is built from this repository's source. Both installers verify every downloaded PHAR against its pinned SHA-256. ClaimAndProtect 1.0.1 was evaluated but excluded from the downloadable pack because its released PHAR fails at startup on the pinned PM5 runtime with a missing SimplePacketHandler class; the build omits it rather than shipping a crashing Roleplay backend.

## Production deployment

Follow the [production deployment checklist](docs/PRODUCTION-CHECKLIST.md) for host-account isolation, exact firewall rules, backups, authentication trade-offs and launch checks.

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

**Security warning:** WaterdogPE offline mode cannot verify that a connecting player owns the supplied Bedrock username/Gamertag. Password login protects an account after registration, but cannot prove who owns a name before its first registration. An attacker may claim an unused name first. Use a unique password of at least 12 characters (the new-install default) and enable Xbox Live authentication on a public production server where identity verification is required.

NetworkSuite stores password hashes with PHP password_hash(); it never stores plaintext passwords. New installations require at least 12 password characters. Five failed password attempts create a persistent five-minute account lock. XUIDs are bound when an authenticated XUID is available; offline-created accounts can be bound following a successful password login after Xbox authentication is enabled.

## Requirements

### Linux x86_64 VPS
- Java 17 or newer for WaterdogPE
- Bash, curl, tar, unzip, Python 3, sha256sum, find and zip
- tmux for the three-process network session
- 4 GB RAM is a practical minimum; 6–8 GB is recommended for both backends and proxy

### Windows Server x64 VPS
- Windows Server x64 with PowerShell 5.1+
- The downloadable Windows release includes a portable Eclipse Temurin JDK 21 x64 and Microsoft Visual C++ 2015–2022 Redistributable installer; no separate Java install is needed to launch that prebuilt package.
- Source installation via `scripts/install.ps1` still requires Java 17+ and the Microsoft Visual C++ 2015–2022 Redistributable (x64).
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

## Staff, ranks and moderation

RankSystem starts with **Guest** as the default rank. The configured hierarchy is:

`Guest → VIP → Helper → Moderator → Admin → Owner`

Assign a rank from a PocketMine backend console after verifying the player's identity:

    ranks setrank <player> VIP
    ranks setrank <player> Helper
    ranks setrank <player> Moderator
    ranks setrank <player> Admin
    ranks setrank <player> Owner

Do not assign Owner/Admin by an unverified Gamertag while Xbox Live authentication is disabled. The offline proxy cannot prove ownership of a name before its first account registration.

Network-wide moderation commands are provided by NetworkSuite and use one shared, locked data file for both backend processes:

| Command | Purpose |
|---|---|
| `/netkick <player> <reason>` | Kick across the network |
| `/netban <player> <reason>` | Permanent network ban |
| `/nettempban <player> <duration> <reason>` | Temporary network ban |
| `/netunban <player>` | Remove network ban |
| `/netmute <player> <reason>` | Permanent network mute |
| `/nettempmute <player> <duration> <reason>` | Temporary network mute |
| `/netunmute <player>` | Remove network mute |
| `/netwarn <player> <reason>` | Add warning |
| `/netwarnings <player>` | View warning history |
| `/netclearwarns <player>` | Clear warning history |

Durations accept `30m`, `12h`, `7d`, `2w`, or combinations such as `1d12h`. Four warnings trigger a six-hour network mute by default; adjust `moderation.max-warnings` and `moderation.auto-mute-seconds` in both NetworkSuite configs to change this policy. The moderation file includes a bounded audit trail and uses a lock file plus recoverable replace operations so simultaneous Lobby/Roleplay writes do not overwrite each other.

BanSystem's own ban, mute and warning modules are deliberately disabled. Those modules store records locally by default and its Waterdog cross-server bridge requires extra proxy/server plugins; NetworkSuite is the single network-wide source of truth for bans, mutes and warnings. BanSystem remains enabled for staff tools such as `/freeze`, `/spectate`, `/vanish` and per-backend `/chatmute`. These staff-tool states are local to the backend where the command is used.

### Plugin controls

- `/ft` or `/floatingtext` — manage holograms; Admin/Owner only.
- `/badwordblocker` — administrative chat-filter controls; Admin/Owner only.

## Worlds and maps

PocketMine generates a clean default world for each backend. MultiWorld 2.1.2 is installed on Roleplay for world management and custom generators. WorldGuardPlugin 3.0.2 adds admin-managed region flags and member access on Roleplay; the Admin rank (and inherited Owner rank) receives its management permission through RankSystem. See [Roleplay region operations](docs/ROLEPLAY-REGIONS.md) to define the spawn and protected areas. The Lobby remains protected by NetworkSuite. Useful console/player commands include `/mw list`, `/mw create`, `/mw load`, `/mw setspawn`, `/mw teleport` and `/mw unload`; see the [upstream MultiWorld project](https://github.com/CzechPMDevs/MultiWorld) for exact arguments and generator options. **No custom-built Lobby or Roleplay map is bundled** because no map was provided. Import your own licensed worlds or create them with MultiWorld.

PocketMine-compatible software is not the official Vanilla Bedrock Dedicated Server. Some Vanilla mechanics, such as full redstone behavior and complete mob AI, are not implemented.

## Downloadable server packages

The GitHub Actions workflow **Build downloadable Bedrock server pack** builds two complete runtime archives after pushes to main:

- **bedrock-network-linux-x64** — Linux x86_64 package.
- **bedrock-network-windows-x64** — Windows Server x64 package.

The workflow publishes a versioned **GitHub Release** automatically after both operating-system packages pass their install and security checks. Open [Releases](https://github.com/thedeverfankhajo-bot/Config/releases/latest) and download the matching ZIP plus its `.sha256` file:

- **bedrock-network-linux-x64.zip** — Linux x86_64 VPS.
- **bedrock-network-windows-x64.zip** — Windows Server x64 VPS; the ZIP itself is targeted at **500 MB decimal** (between 500,000,000 bytes and 500 MiB) and includes the portable Temurin JDK 21, the Microsoft Visual C++ 2015–2022 x64 Redistributable installer, both PocketMine-compatible backends, WaterdogPE, pinned plugins and the network configuration.

The Windows launcher automatically prefers the bundled JDK and falls back to system Java only when using an older/manual installation that does not contain `tools/java`. The Windows archive is stored without outer ZIP compression because PHP/JDK/JAR/PHAR files are already compressed or binary. Optional JDK jlink inputs are trimmed only as needed for the 500 MB target; the Java runtime modules remain intact. The companion checksum is always provided. Linux remains a separate, smaller archive. The same platform builds are also kept as GitHub Actions artifacts for 90 days.

## Authentication and plugin compatibility

Unauthenticated Lobby players can use only `/login` and `/register`. Other player commands are cancelled until authentication succeeds, in addition to the existing movement, chat, interaction, item-drop and damage restrictions.

The packaged third-party plugins are pinned by version and SHA-256 in `config/plugins/manifest.yml`. New plugins are added only after checking their declared API range, maintenance status, license and runtime behavior. Some plugins advertise a broad PM5 API range but directly use PocketMine network packet internals; that can make them incompatible with the Axolotl-PM continuation. Avoid installing unverified PHARs or duplicate economy, transfer, rank or moderation systems.

## Shared storage, database and backups

The two backends are designed to run on the same VPS and share these files:

- `shared-data/RankSystem.db` — rank assignments and permissions, via SQLite.
- `shared-data/NetworkSuite/moderation.json` and its lock file — network-wide bans, mutes, kicks, warnings and audit entries.

Keep `shared-data/` on the same local disk as both backends. Do not place the SQLite file on a network filesystem. For multiple physical VPS hosts, configure RankSystem to use a protected MySQL service and replace NetworkSuite's local shared moderation storage with a database-backed service before splitting the backends across hosts. The current file-based moderation and rank-sharing design is for two backend processes on one machine.

BanSystem staff tools use per-backend local storage; its own ban/mute/warn modules are off to avoid two competing sanction databases. Use the NetworkSuite `/net*` commands for sanctions that must apply in both Lobby and Roleplay.

Back up the following while the PocketMine processes are stopped cleanly:

- `lobby/worlds/` and `roleplay/worlds/`
- `lobby/plugin_data/NetworkSuite/accounts.json`
- `roleplay/plugin_data/NetworkSuite/roleplay.json`
- `shared-data/RankSystem.db` and any `RankSystem.db-wal` / `RankSystem.db-shm` files
- `shared-data/NetworkSuite/moderation.json`
- `proxy/config.yml`

## Upstream references

- Axolotl-PM PocketMine-MP continuation: https://github.com/axolotl-pm/PocketMine-MP
- Axolotl-PM PHP binaries: https://github.com/axolotl-pm/PHP-Binaries
- WaterdogPE and NetherNet setup: https://docs.waterdog.dev/waterdogpe-setup/nethernet-configuration
- WaterdogPE startup: https://docs.waterdog.dev/waterdogpe-setup/starting-waterdog
- WaterdogPE proxy configuration: https://docs.waterdog.dev/waterdogpe-setup/proxy-configuration
- WDPEPMTransfer: https://plugins.vanillamine.com/p/WDPEPMTransfer
- MultiWorld: https://plugins.vanillamine.com/p/MultiWorld
- RankSystem: https://github.com/IvanCraft623/RankSystem
- ScoreHud: https://plugins.vanillamine.com/p/ScoreHud
- BadWordBlocker: https://plugins.vanillamine.com/p/BadWordBlocker
- BanSystem: https://plugins.vanillamine.com/p/BanSystem
- FloatingText: https://plugins.vanillamine.com/p/FloatingText
- WorldGuardPlugin: https://plugins.vanillamine.com/p/WorldGuardPlugin
- ClaimAndProtect: https://plugins.vanillamine.com/p/ClaimAndProtect

## Validation status

GitHub Actions tests the unauthenticated-command allow-list, checks PHP syntax, builds the NetworkSuite PHAR, parses PowerShell scripts, and checks shell-script syntax. The package workflows install the pinned plugin stack on both operating systems, prepare the shared RankSystem and NetworkSuite data paths, bootstrap both PocketMine backends, validate plugin files and security defaults, test the Xbox Live toggle in both directions, and produce OS-specific ZIP artifacts with SHA-256 checksums. A separate release job assembles the multi-platform offline bundle, enforces the 500 MiB combined ZIP budget, verifies checksums, and publishes all three archives as a versioned GitHub Release. A successful CI/package run verifies installation and startup, not full in-game behaviour. Test rank changes, moderation across both backends, NetherNet connectivity and gameplay with real Bedrock clients before opening the public server.
