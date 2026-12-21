#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${1:-$HOME/bedrock-network}"
CONFIG="$ROOT/proxy/config.yml"
[[ -f "$CONFIG" ]] || { echo "Missing $CONFIG; run install.sh first." >&2; exit 1; }

PUBLIC_IP="${PUBLIC_IP:-}"
if [[ -z "$PUBLIC_IP" ]]; then
  PUBLIC_IP="$(curl -4fsS --max-time 8 https://api.ipify.org 2>/dev/null || true)"
fi

if [[ -z "$PUBLIC_IP" ]]; then
  echo "WARNING: Could not auto-detect a public IP address."
  echo "Set PUBLIC_IP and rerun, or edit nethernet.signaling.advertise_addresses in $CONFIG."
  echo "Example: PUBLIC_IP=198.51.100.10 bash $0 \"$ROOT\""
  exit 0
fi

python3 - "$CONFIG" "$PUBLIC_IP" <<'PY'
from pathlib import Path
import ipaddress, sys

path = Path(sys.argv[1])
address = str(ipaddress.ip_address(sys.argv[2]))
lines = path.read_text(encoding="utf-8").splitlines()
start = next((i for i, line in enumerate(lines) if line.strip() == "nethernet:"), None)
if start is None:
    raise SystemExit("No top-level nethernet section found in Waterdog config.")
signaling = next(
    (i for i in range(start + 1, len(lines))
     if lines[i].strip() == "signaling:" and lines[i].startswith("  ")),
    None
)
if signaling is None:
    raise SystemExit("No nethernet.signaling section found in Waterdog config.")

for i in range(signaling + 1, len(lines)):
    line = lines[i]
    if line and not line.startswith("    "):
        break
    if line.startswith("    advertise_addresses:"):
        end = i + 1
        while end < len(lines) and (lines[end].startswith("      - ") or lines[end] == ""):
            end += 1
        lines[i:end] = ["    advertise_addresses:", f'      - "{address}"']
        path.write_text("\n".join(lines) + "\n", encoding="utf-8")
        print(f"Configured NetherNet advertised public address: {address}")
        break
else:
    raise SystemExit("nethernet.signaling.advertise_addresses was not found.")
PY
