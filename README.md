# Bedrock Network — PocketMine-MP API 5 + WaterdogPE

A multi-server Minecraft Bedrock network built with **two PocketMine-MP API 5 backends** and a **WaterdogPE proxy**. This repository contains the server plugin source, configuration, integrity-checked plugin downloads, installer, startup scripts, and GitHub Actions packaging workflow. It is not a rank-only configuration.

## Included services

| Component | Purpose |
|---|---|
| WaterdogPE | Public Bedrock proxy, Lobby-first routing, and backend transfers |
| Lobby backend | Login/register forms, authentication timeout, Lobby menu, protected Lobby area |
| Roleplay backend | Local chat, RP actions, scene descriptions, dice, balance, player payments, jobs, and rules |
| NetworkSuite | Custom PocketMine API 5 plugin implementing authentication, Lobby menu, economy, jobs, chat, and network routing |
| WDPEPMTransfer | Backend-to-backend transfer plugin (installed on both backends) |
| MultiWorld | Additional world management (installed on Roleplay) |

The installer downloads PocketMine-MP and WaterdogPE from their upstream release channels. Third-party plugins are downloaded from VanillaMine only after SHA-256 verification. Runtime binaries are generated/downloaded by the installer and are not committed as opaque files in Git.

## Network topology

    Bedrock clients
          |
          | UDP 19132 (public)
          v
       WaterdogPE
         /    \
        /      \
127.0.0.1:19133  127.0.0.1:19134
     Lobby          Roleplay

**Only UDP/19132 should be publicly reachable.** The PocketMine backends bind to loopback. Keep UDP/19133 and UDP/19134 private and do not expose them to the internet.

## Xbox Live authentication (OFF by default)

As requested, the WaterdogPE configuration ships with:

    online_mode: false

To enable Xbox Live authentication later:

    bash scripts/set-xbox-auth.sh "$HOME/bedrock-network" true

To disable it again:

    bash scripts/set-xbox-auth.sh "$HOME/bedrock-network" false

Both PocketMine backends always use `xbox-auth=false` and `player.verify-xuid=false`, as required for WaterdogPE downstream connections. The toggle changes Xbox authentication at the proxy, not at the backend.

**Important security warning:** WaterdogPE's offline mode does not verify that a connecting player owns the supplied Bedrock username/Gamertag. The NetworkSuite password protects an account after it has been registered, but it cannot prove the identity of the rightful owner before that first registration. An attacker may claim an unused name first. Use a strong unique password and enable Xbox Live authentication for any public production network where username impersonation is unacceptable. See the WaterdogPE documentation for the exact behavior of `online_mode` and downstream settings.

NetworkSuite stores password hashes using PHP `password_hash()`; plaintext passwords are not stored. Failed login attempts are persisted in the account file and trigger a five-minute account lock after the configured threshold. XUIDs are bound when an authenticated XUID is available; offline-created accounts can be bound after a successful password login when Xbox Live is enabled later.

## Requirements

- Linux x86_64
- Java 17 or newer for WaterdogPE
- Bash, curl, tar, unzip, Python 3, sha256sum, find, and zip
- tmux to keep the three processes running in one session
- 4 GB RAM is a practical minimum; 6–8 GB is recommended for two backends plus the proxy
- Enough disk for both PocketMine runtimes, worlds, plugins, and backups

Run the service as an unprivileged Linux user, not as root.

## Install

    git clone https://github.com/thedeverfankhajo-bot/Config.git
    cd Config
    bash scripts/install.sh "$HOME/bedrock-network"

The installer:
1. Checks Java 17+ and required commands.
2. Downloads two stable PocketMine-MP runtimes.
3. Builds the custom NetworkSuite PHAR for both backend servers.
4. Downloads WDPEPMTransfer and MultiWorld and checks their published SHA-256 digests.
5. Generates backend properties and the WaterdogPE proxy configuration.
6. Starts each PocketMine backend once to generate its default configuration and world, then applies the Waterdog-compatible security settings.

Start the network:

    bash scripts/start-network.sh "$HOME/bedrock-network"

The launcher starts Lobby first, waits for PocketMine to report ready, then starts Roleplay and waits for it, and only then starts WaterdogPE. Attach to the consoles:

    tmux attach -t bedrock-network

The tmux windows are Lobby, Roleplay, and Proxy. Use `stop` in each PocketMine console before stopping WaterdogPE.

## Player commands

### Lobby

- `/register` — create a network account
- `/login` — log in to an existing account
- `/menu` — open the Lobby menu
- `/rp` — transfer to Roleplay

### Roleplay

- `/hub` — return to Lobby
- `/rpme <text>` — roleplay action
- `/do <text>` — describe a scene
- `/roll [maximum]` — roll a random number (maximum 1,000)
- `/balance` — view your balance
- `/pay <player> <amount>` — pay another online player
- `/jobs` — list implemented jobs
- `/job [miner|builder]` — view or select a job
- `/rules` — show roleplay rules
- `/setmoney <player> <amount>` — operator-only balance adjustment

Miner and Builder rewards are cooldown-limited to reduce block-spam farming. The economy is stored in the Roleplay plugin data directory and survives restarts. Other job types can be added later; only Miner and Builder are currently implemented with activity rewards.

## Worlds and maps

PocketMine generates a clean default world for each backend. MultiWorld is installed on Roleplay for creating and managing additional worlds. **No custom-built Lobby or Roleplay map is bundled** because no map was provided. Import your own licensed worlds or create them with MultiWorld.

PocketMine-MP is not the official Vanilla Bedrock Dedicated Server. Some Vanilla mechanics, such as full redstone behavior and complete mob AI, are not implemented by PocketMine-MP.

## Downloadable server package

The GitHub Actions workflow named **Build downloadable Bedrock server pack** runs after pushes to `main`. It installs both PocketMine backends, WaterdogPE, and all listed plugins, then creates a runtime ZIP and SHA-256 checksum as an Actions artifact. The artifact is retained for 14 days. The actual archive size depends on the upstream PocketMine and Waterdog builds downloaded at package time; the repository does not falsely pin a guessed size.

Open the repository's **Actions** tab, select the latest successful `Build downloadable Bedrock server pack` run, and download the `bedrock-network-linux-x64` artifact.

## Backups

Stop both PocketMine servers cleanly before backing up:

- `lobby/worlds/`
- `roleplay/worlds/`
- `lobby/plugins/NetworkSuite/accounts.json`
- `roleplay/plugins/NetworkSuite/roleplay.json`
- `proxy/config.yml`

## Upstream references

- PocketMine-MP documentation: https://doc.pmmp.io/
- PocketMine-MP installation: https://doc.pmmp.io/en/rtfd/installation/
- WaterdogPE startup: https://docs.waterdog.dev/waterdogpe-setup/starting-waterdog
- WaterdogPE proxy configuration: https://docs.waterdog.dev/waterdogpe-setup/proxy-configuration
- WDPEPMTransfer: https://plugins.vanillamine.com/p/WDPEPMTransfer
- MultiWorld: https://plugins.vanillamine.com/p/MultiWorld

## Validation status

GitHub Actions checks PHP syntax, builds the custom PHAR, validates shell-script syntax, downloads the runtime dependencies, and verifies that the expected components are present in the package. A successful CI/package run is not an end-to-end Bedrock client test: the final network still needs a real VPS/client test for the target client version, firewall, DNS, player transfers, and gameplay.
