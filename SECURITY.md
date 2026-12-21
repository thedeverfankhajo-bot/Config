# Security Policy

## Supported deployment

This repository targets the API 5-compatible Axolotl-PM runtime and its pinned plugin set. Keep the proxy, PHP runtime and plugins on the exact versions and checksums recorded by the current release workflow. Do not copy untrusted PHAR files into either backend.

## Xbox Live identity verification

Xbox Live authentication is deliberately **OFF by default** to match the requested setup. With WaterdogPE offline mode enabled, the server cannot prove that a new connection owns the supplied Gamertag before that name registers an account. A malicious player may register an unused name first.

For a public production server, enable Xbox Live authentication at the proxy and restart WaterdogPE:

- Linux: `bash "$HOME/bedrock-network/scripts/set-xbox-auth.sh" "$HOME/bedrock-network" true`
- Windows: `powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\bedrock-network\scripts\set-xbox-auth.ps1" -Root "$env:USERPROFILE\bedrock-network" -Enabled`

Keep both backend listeners in offline downstream mode behind WaterdogPE; do not expose them directly. Never grant Owner/Admin privileges to a name until its identity has been independently verified. Require a unique password of at least 8 characters and do not reuse passwords from other services.

## Network exposure

Only expose the WaterdogPE public entry ports:

- TCP 19132 — NetherNet signaling
- UDP 19132 — RakNet compatibility
- UDP 19135 — NetherNet media transport

Lobby and Roleplay must remain bound to `127.0.0.1` on UDP 19133 and 19134. Do not open or forward backend ports in the VPS firewall or provider firewall. Set the actual public IP in the NetherNet advertise-address configuration when auto-detection is not correct.

## Host and access controls

- Run Linux services as a dedicated unprivileged user, never as root.
- Restrict Windows Server administration to trusted administrators; keep PowerShell execution policy changes scoped to the current process when installing.
- Restrict RCON/console and VPS SSH/RDP access at the host firewall and provider panel.
- Do not commit credentials, private keys, live account files, databases, player data, or production configuration containing secrets.
- Keep Java, PHP, the operating system and the VPS firewall patched.

## Accounts, storage and backups

NetworkSuite stores password hashes rather than plaintext passwords and applies persistent lockout after repeated failed logins. This does not replace Xbox Live identity verification. Keep the shared rank database and moderation data on the same local disk as both backend processes; do not place SQLite on a network filesystem.

Back up worlds, Lobby accounts, Roleplay economy data, the shared RankSystem SQLite database (including WAL/SHM files when present), network moderation data and the Waterdog configuration. Stop the backend processes cleanly before taking a file-level backup. Encrypt backups at rest and restrict access.

## Reporting a vulnerability

Do not publish working exploits or secrets in a public issue. Use GitHub's private security advisory flow for this repository:
https://github.com/thedeverfankhajo-bot/Config/security/advisories/new
