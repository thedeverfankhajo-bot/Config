# Bedrock Network — API 5 compatible PocketMine + WaterdogPE

A multi-server Bedrock network with two PocketMine API 5-compatible backends and a WaterdogPE proxy. The repository includes an English custom plugin, Lobby login, Roleplay features, network configuration, checksum-verified runtime downloads, installer, startup scripts and GitHub Actions packaging workflow. It is not a rank-only config.

## Runtime versions

- Server core: Axolotl-PM 5.53.0, an API 5-compatible maintained continuation of PocketMine-MP.
- Target Bedrock client: 1.26.70 (release 5.53.0 published 9 December 2026).
- Runtime: PHP 8.4 build packaged for PM5, downloaded from the matching Axolotl-PM PHP release.
- Proxy: latest WaterdogPE release, with its GitHub release SHA-256 digest verified during installation.

The original PocketMine-MP upstream was archived in July 2026 and its last official release predates current Bedrock clients. This installer therefore does not use the retired get.pmmp.io version API. It pins Axolotl-PM runtime assets and validates their SHA-256 hashes before use.

**Client compatibility note:** Minecraft Bedrock 26.71 was released as a hotfix after the server's 1.26.70 target. This source package has not been tested with a real 26.71 client in this environment. Test with your intended client build before opening the public server; if the client protocol changed, use a newer Axolotl-PM release when available.

## Included services

| Component | Purpose |
|---|---|
| WaterdogPE | Public Bedrock proxy, Lobby-first route and transfer between backends |
| Lobby backend | Login/register forms, authentication timeout, lobby menu and protected spawn area |
| Roleplay backend | Local chat, RP actions, scene descriptions, dice, balance, payments, jobs and rules |
| NetworkSuite | Custom API 5 plugin implementing authentication, Lobby menu, economy, jobs, chat and routing |
| WDPEPMTransfer | Backend-to-backend transfer plugin on both PocketMine nodes |
| MultiWorld | Additional world management on Roleplay |

Only UDP/19132 should be publicly reachable. Lobby and Roleplay bind to 127.0.0.1 on UDP/19133 and UDP/19134. Do not expose backend ports to the internet.

## Xbox Live authentication — OFF by default

The proxy ships with:

    online_mode: false

To enable Xbox Live authentication later:

    bash scripts/set-xbox-auth.sh "$HOME/bedrock-network" true

To disable it:

    bash scripts/set-xbox-auth.sh "$HOME/bedrock-network" false

Both PocketMine backends always use `xbox-auth=false` and `player.verify-xuid=false` for Waterdog downstream forwarding. The toggle changes Xbox authentication at the proxy, not at the backend.

**Security warning:** WaterdogPE offline mode does not verify that a connecting player owns the supplied Bedrock username/Gamertag. Password login protects an account after registration, but cannot prove who owns a name before its first registration. An attacker may claim an unused name first. Use a strong unique password and enable Xbox Live authentication on public production servers where name impersonation is unacceptable.

NetworkSuite stores password hashes with PHP `password_hash()`; it never stores plaintext passwords. Five failed password attempts create a persistent five-minute account lock. XUIDs are bound when an authenticated XUID is available; offline-created accounts can be bound following a successful password login after Xbox authentication is enabled.

## Requirements

- Linux x86_64
- Java 17 or newer for WaterdogPE
- Bash, curl, tar, unzip, Python 3, sha256sum, find and zip
- tmux for the three-process network session
- 4 GB RAM is a practical minimum; 6–8 GB is recommended for both backends and proxy
- Enough disk for both PHP runtimes, worlds, plugins and backups

Run the service as an unprivileged Linux user, not as root.

## Install

    git clone https://github.com/thedeverfankhajo-bot/Config.git
    cd Config
    bash scripts/install.sh "$HOME/bedrock-network"

The installer:
1. Downloads the Axolotl-PM PHP runtime, server PHAR and start script, verifying each SHA-256.
2. Builds NetworkSuite PHAR for both backend servers.
3. Downloads WDPEPMTransfer and MultiWorld and verifies their SHA-256 digests.
4. Downloads the latest WaterdogPE release and verifies its SHA-256 release digest.
5. Generates backend properties and the Waterdog proxy configuration.
6. Starts each PocketMine backend once to generate its default configuration and world, then applies Waterdog-compatible downstream settings.

Start the network:

    bash scripts/start-network.sh "$HOME/bedrock-network"

The launcher starts Lobby first and waits for PocketMine readiness, then starts Roleplay and waits for it, then starts WaterdogPE. Attach to the consoles:

    tmux attach -t bedrock-network

The tmux windows are Lobby, Roleplay and Proxy. Use `stop` in each PocketMine console before stopping WaterdogPE.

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

## Worlds and maps

PocketMine generates a clean default world for each backend. MultiWorld is installed on Roleplay for creating and managing additional worlds. **No custom-built Lobby or Roleplay map is bundled** because no map was provided. Import your own licensed worlds or create them with MultiWorld.

PocketMine-compatible software is not the official Vanilla Bedrock Dedicated Server. Some Vanilla mechanics, such as full redstone behavior and complete mob AI, are not implemented.

## Downloadable server package

The GitHub Actions workflow **Build downloadable Bedrock server pack** runs after pushes to `main`. It installs both PocketMine backends, WaterdogPE and all listed plugins, validates the generated runtime configuration, and creates a ZIP plus SHA-256 checksum as an Actions artifact. The artifact is retained for 14 days.

Open the repository **Actions** tab, select the latest successful `Build downloadable Bedrock server pack` run, and download the `bedrock-network-linux-x64` artifact. The archive size depends on the upstream runtime releases; it is not guessed or hard-coded.

## Backups

Stop both PocketMine servers cleanly before backing up:

- `lobby/worlds/`
- `roleplay/worlds/`
- `lobby/plugins/NetworkSuite/accounts.json`
- `roleplay/plugins/NetworkSuite/roleplay.json`
- `proxy/config.yml`

## Upstream references

- Axolotl-PM PocketMine-MP continuation: https://github.com/axolotl-pm/PocketMine-MP
- Axolotl-PM PHP binaries: https://github.com/axolotl-pm/PHP-Binaries
- WaterdogPE: https://github.com/WaterdogPE/WaterdogPE
- PocketMine plugin API documentation: https://doc.pmmp.io/
- WaterdogPE startup: https://docs.waterdog.dev/waterdogpe-setup/starting-waterdog
- WaterdogPE proxy configuration: https://docs.waterdog.dev/waterdogpe-setup/proxy-configuration
- WDPEPMTransfer: https://plugins.vanillamine.com/p/WDPEPMTransfer
- MultiWorld: https://plugins.vanillamine.com/p/MultiWorld

## Validation status

GitHub Actions checks PHP syntax, builds the custom PHAR and validates shell-script syntax. The package workflow additionally downloads and verifies all runtime assets, starts both PocketMine backends for bootstrap, checks proxy/backend security defaults, and produces the runtime ZIP. A successful CI/package run is not a full client-play test; verify client protocol compatibility, transfers, gameplay and firewall settings on the actual VPS before public launch.
