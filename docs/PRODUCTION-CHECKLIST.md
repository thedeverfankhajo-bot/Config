# Production deployment checklist

Use this checklist before exposing a Bedrock Network installation to the public internet.

## 1. Install and run with a restricted host account

### Linux

Create a dedicated, unprivileged service account and install under its home directory. Do not run PocketMine, WaterdogPE or the installer as root for normal operation.

```bash
sudo adduser --disabled-password --gecos "" bedrock
sudo -iu bedrock
git clone https://github.com/thedeverfankhajo-bot/Config.git
cd Config
bash scripts/install.sh "$HOME/bedrock-network"
bash "$HOME/bedrock-network/scripts/start-network.sh" "$HOME/bedrock-network"
```

Restrict the server directory and backups to the service account and authorized administrators. Do not expose the tmux console, SSH or host management interfaces publicly.

### Windows Server

Use a dedicated local service account for the game processes where operationally practical. Keep PowerShell installation-policy changes scoped to the current process. Restrict RDP and local administrator membership to trusted administrators; do not make the game process an unrestricted administrator.

## 2. Open only proxy ports

The proxy is the only public entry point. The Lobby and Roleplay backends must stay bound to loopback:

| Listener | Exposure | Purpose |
|---|---|---|
| TCP 19132 | Public | NetherNet signaling |
| UDP 19132 | Public | Legacy RakNet compatibility |
| UDP 19135 | Public | Configured NetherNet media socket |
| UDP 19133 | Loopback only | Lobby backend |
| UDP 19134 | Loopback only | Roleplay backend |

If UFW is already enabled on Linux, add only the proxy rules:

```bash
sudo ufw allow 19132/tcp comment 'Bedrock Waterdog signaling'
sudo ufw allow 19132/udp comment 'Bedrock legacy RakNet'
sudo ufw allow 19135/udp comment 'Bedrock NetherNet media'
sudo ufw status numbered
```

Do not blindly enable UFW on a remote VPS. Before enabling it, add an allow rule for the SSH port you actually use and confirm your provider firewall permits that management path.

On Windows Server, run the following in an elevated PowerShell session:

```powershell
New-NetFirewallRule -DisplayName "Bedrock Waterdog - NetherNet signaling" -Direction Inbound -Action Allow -Protocol TCP -LocalPort 19132
New-NetFirewallRule -DisplayName "Bedrock Waterdog - Legacy RakNet" -Direction Inbound -Action Allow -Protocol UDP -LocalPort 19132
New-NetFirewallRule -DisplayName "Bedrock Waterdog - NetherNet media" -Direction Inbound -Action Allow -Protocol UDP -LocalPort 19135
```

Apply equivalent rules in the VPS provider firewall or security group. Never add public inbound rules for backend ports 19133 or 19134. Keep `servers.lobby.address` and `servers.roleplay.address` pointed at `127.0.0.1`.

## 3. Authentication and account ownership

- The required default is preserved: WaterdogPE `online_mode: false` (Xbox Live authentication OFF).
- Offline mode cannot verify ownership of an unused Gamertag before its first account registration. A player can register an unused name first. Password login does not fix that first-claim identity problem.
- For a public production network where player identity and staff accountability matter, enable Xbox Live authentication with the platform-specific `set-xbox-auth` script, then restart WaterdogPE.
- Keep the password minimum at 12 characters for new deployments. Do not reuse passwords from other services. NetworkSuite stores password hashes, not plaintext passwords.
- If migrating an existing installation, review existing account password lengths before raising the configured minimum: the minimum is checked on login as well as registration. A shorter existing password will be rejected until it is changed or the configured minimum is deliberately lowered.
- Never grant Admin or Owner based only on an unverified Gamertag while Xbox authentication is off. Assign privileged ranks from a trusted backend console after independent identity verification.
- Keep the default login timeout, failed-login limit and five-minute lockout enabled. Review suspicious authentication failures.

Xbox Live toggle commands are documented in the repository README and are available for both Linux and Windows.

## 4. Plugin, permission and network controls

- Keep the PHAR versions and SHA-256 hashes pinned in `config/plugins/manifest.yml`. Do not copy random PHAR files into `plugins/`.
- Keep NetworkSuite as the network-wide moderation source of truth. Do not enable BanSystem separate ban, mute or warning stores unless the network moderation design is migrated deliberately.
- Restrict `WorldGuardPlugin.permission`, RankSystem administration permissions, MultiWorld management and NetworkSuite moderation commands to trusted staff ranks.
- Define and inspect the real Roleplay spawn region after the first world is generated. The repository does not bundle a custom map or pre-defined spawn region.
- Do not expose query/RCON or backend management interfaces to the internet.

See [the plugin registry](PLUGIN-REGISTRY.md) for plugin scope, provenance, API declarations, licenses and overlap controls.

## 5. Backups and recovery

Stop both PocketMine backends cleanly before taking a filesystem-level backup. Back up these paths together:

- `lobby/worlds/` and `roleplay/worlds/`
- `lobby/plugin_data/NetworkSuite/accounts.json`
- `roleplay/plugin_data/NetworkSuite/roleplay.json`
- `shared-data/RankSystem.db` and any `RankSystem.db-wal` / `RankSystem.db-shm` files
- `shared-data/NetworkSuite/moderation.json`
- `proxy/config.yml` and the NetherNet identity file under `proxy/nethernet/`

Encrypt backups at rest, restrict read access, retain more than one recovery point and test restoration on a separate host. Do not commit live account files, databases, private keys or backups to GitHub.

## 6. Capacity and release verification

- 4 GB RAM is the documented practical minimum; 6–8 GB is recommended for the proxy and both backends. Reserve additional disk for worlds and backups.
- The release contains separate Linux x86_64 and Windows Server x64 archives and a multi-platform offline bundle. Verify the adjacent `.sha256` file before extraction.
- The CI workflow checks plugin pins, the auth command allow-list, configuration defaults, installer syntax, both OS package outputs, and the 500 MiB aggregate ZIP budget.
- CI does not replace a live connection test. Test joining from the Bedrock versions your community actually uses, login/register, transfers in both directions, rank assignment, moderation across both backends, region flags, chat filtering, economy persistence, graceful shutdown and restore before public launch.
- The current core target is Axolotl-PM 5.53.0 for Bedrock 1.26.70. A newer client protocol needs a compatible runtime/plugin update and a fresh test before production rollout.