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
  echo "Set PUBLIC_IP or edit nethernet.advertise_addresses in $CONFIG."
  echo "Example: PUBLIC_IP=198.51.100.10 bash $0 \"$ROOT\""
  exit 0
fi

python3 - "$CONFIG" "$PUBLIC_IP" <<'PY'
from pathlib import Path
import ipaddress, sys

path = Path(sys.argv[1])
address = str(ipaddress.ip_address(sys.argv[2]))
lines = path.read_text(encoding="utf-8").splitlines()
start = next((i for i, line in enumerate(lines) if line == "nethernet:"), None)
if start is None:
    raise SystemExit("No top-level nethernet section found in Waterdog config.")

end = next((i for i in range(start + 1, len(lines)) if lines[i] and not lines[i].startswith(" ")), len(lines))
key = next((i for i in range(start + 1, end) if lines[i].startswith("  advertise_addresses:")), None)
if key is None:
    raise SystemExit("nethernet.advertise_addresses was not found in current Waterdog config.")

replace_end = key + 1
while replace_end < end and (lines[replace_end].startswith("    - ") or lines[replace_end] == ""):
    replace_end += 1
lines[key:replace_end] = ["  advertise_addresses:", f'    - "{address}"']
path.write_text("\n".join(lines) + "\n", encoding="utf-8")
print(f"Configured WaterdogPE NetherNet advertised address: {address}")
PY
