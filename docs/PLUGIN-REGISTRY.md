# Third-party plugin registry

This file records the provenance of every third-party PHAR distributed by this repository. Exact download URLs and SHA-256 pins remain authoritative in [manifest.yml](../config/plugins/manifest.yml), and both installers enforce those hashes before copying a plugin into a backend.

| Plugin | Version | Installed on | Purpose | Declared API range | License | Upstream |
|---|---:|---|---|---|---|---|
| RankSystem | 1.2.2 | Lobby + Roleplay | Rank inheritance, rank metadata and permission management | 5.36.0–5.99.0 | Apache-2.0 | [IvanCraft623/RankSystem](https://github.com/IvanCraft623/RankSystem) |
| ScoreHud | 8.0.0 | Lobby + Roleplay | Bedrock scoreboard and player/server placeholders | 5.0.0–5.99.0 | GPL-3.0 | [Ifera/ScoreHud](https://github.com/Ifera/ScoreHud) |
| BadWordBlocker | 2.0.4 | Lobby + Roleplay | Chat, sign, spam, caps and address filtering | 5.0.0–5.99.0 | MIT | [survanetwork/BadWordBlocker](https://github.com/survanetwork/BadWordBlocker) |
| BanSystem | 3.2.0 | Lobby + Roleplay | Staff utilities such as freeze, spectate and vanish | 5.0.0–5.99.0 | Apache-2.0 | [r3pt1s/BanSystem](https://github.com/r3pt1s/BanSystem) |
| FloatingText | 1.0.0 | Lobby + Roleplay | Persistent holograms and floating text | 5.0.0–5.36.0 | MIT | [Poggit release record](https://poggit.pmmp.io/p/FloatingText/1.0.0) |
| WDPEPMTransfer | 1.0.0 | Lobby + Roleplay | WaterdogPE backend transfers | 5.0.0–5.36.0 | LGPL-2.1 | [xwertxy/WDPEPMTransfer](https://github.com/xwertxy/WDPEPMTransfer) |
| MultiWorld | 2.1.2 | Roleplay | World management and world generators | 5.36.0–5.99.0 | GPL-3.0 | [CzechPMDevs/MultiWorld](https://github.com/CzechPMDevs/MultiWorld) |
| WorldGuardPlugin | 3.0.2 | Roleplay | Administrator-defined region and spawn protection | 5.0.0–5.99.0 | MIT | [gamegam/WorldGuard](https://github.com/gamegam/WorldGuard) |

## Custom NetworkSuite

`NetworkSuite` is built from `plugins-src/NetworkSuite/` during installation. It is not downloaded as a third-party PHAR. Its features include:

- Lobby account registration and login forms, password hashing, XUID binding when available, login timeout and failed-login lockout.
- Lobby menu, Roleplay transfer, and return-to-Lobby command.
- Roleplay local chat, scene/action commands, dice roll, economy, Miner and Builder starter jobs.
- Network-wide kick, ban, temporary ban, mute, temporary mute, warning and warning-history operations.
- Shared moderation storage with file locking and recoverable writes for the two backends on the same host.

## Deliberate overlap controls

- NetworkSuite is the source of truth for network-wide bans, mutes and warnings. BanSystem own ban, mute and warn modules are disabled in both backends to avoid duplicate local sanction stores.
- NetworkSuite owns the starter economy and jobs. No second economy plugin is installed.
- MultiWorld and WorldGuardPlugin are installed only on Roleplay. Lobby spawn protection remains in NetworkSuite.
- ClaimAndProtect 1.0.1 is intentionally excluded: its published PHAR failed on the pinned runtime because a required `SimplePacketHandler` class was missing. Do not add it unless a new build is reviewed and passes the server runtime tests.

## Compatibility and support policy

An API declaration is not a guarantee that every plugin feature behaves correctly on every fork or Bedrock protocol. Axolotl-PM preserves the PMMP namespace and loader conventions, but plugins that depend on packet/network internals need real runtime and gameplay testing after core upgrades. The package workflow verifies downloads, hashes, files, configuration and security defaults; it does not replace a real-client gameplay test.

The target runtime is Axolotl-PM 5.53.0 (API 5), targeting Bedrock 1.26.70. Test your intended client build before opening a public server. The repository currently documents 26.71 as not yet verified.

## License compliance

The table records upstream project licenses. Preserve each upstream license and copyright notice when redistributing a plugin. GPL-3.0, LGPL-2.1 and Apache-2.0 components have their respective source, notice and redistribution conditions; this repository does not relicense third-party plugins under a single permissive license. Consult each linked upstream project and its included license for the exact obligations of your distribution.