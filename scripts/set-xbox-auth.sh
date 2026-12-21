#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${1:-$HOME/bedrock-network}"
MODE="${2:-false}"
case "$MODE" in
  true|false) ;;
  *) echo "Usage: $0 <runtime-directory> <true|false>" >&2; exit 2 ;;
esac

PROXY_CONFIG="$ROOT/proxy/config.yml"
[[ -f "$PROXY_CONFIG" ]] || { echo "Missing $PROXY_CONFIG; run install.sh first." >&2; exit 1; }

python3 - "$PROXY_CONFIG" "$MODE" <<'PY'
from pathlib import Path
import re, sys
path = Path(sys.argv[1])
mode = sys.argv[2]
text = path.read_text(encoding="utf-8")
pattern = re.compile(r"(?m)^online_mode\s*:\s*.*$")
if pattern.search(text):
    text = pattern.sub(f"online_mode: {mode}", text, count=1)
else:
    text += f"\nonline_mode: {mode}\n"
path.write_text(text, encoding="utf-8")
PY

for node in lobby roleplay; do
  DIR="$ROOT/$node"
  PROPERTIES="$DIR/server.properties"
  PM_CONFIG="$DIR/pocketmine.yml"
  [[ -f "$PROPERTIES" ]] || { echo "Missing $PROPERTIES; run install.sh first." >&2; exit 1; }
  [[ -f "$PM_CONFIG" ]] || { echo "Missing $PM_CONFIG; start and stop PocketMine once first." >&2; exit 1; }

  set_property() {
    local key="$1" value="$2"
    if grep -qE "^$key=" "$PROPERTIES"; then
      sed -i "s|^$key=.*|$key=$value|" "$PROPERTIES"
    else
      printf '%s=%s\n' "$key" "$value" >> "$PROPERTIES"
    fi
  }
  # Backends always run offline behind WaterdogPE.
  set_property xbox-auth false
  set_property server-ip 127.0.0.1
  set_property enable-query false
  set_property enable-ipv6 false

  # Waterdog downstreams must not perform their own XUID check.
  python3 - "$PM_CONFIG" <<'PY'
from pathlib import Path
import re, sys
path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
pattern = re.compile(r"(?m)^(\s*)verify-xuid\s*:\s*[^\n]*$")
match = pattern.search(text)
if match:
    indent = match.group(1)
    text = pattern.sub(indent + "verify-xuid: false", text, count=1)
else:
    player = re.search(r"(?m)^(\s*)player\s*:\s*(?:#.*)?$", text)
    if player:
        indent = player.group(1)
        pos = player.end()
        text = text[:pos] + "\n" + indent + "  verify-xuid: false" + text[pos:]
    else:
        text = text.rstrip() + "\n\nplayer:\n  verify-xuid: false\n"
path.write_text(text, encoding="utf-8")
PY
done

if [[ "$MODE" == "true" ]]; then
  echo "Xbox Live authentication is ENABLED at WaterdogPE."
  echo "Backend xbox-auth remains false and player.verify-xuid=false for proxy forwarding."
else
  echo "Xbox Live authentication is DISABLED at WaterdogPE (requested default)."
  echo "Backend xbox-auth remains false and player.verify-xuid=false for proxy forwarding."
  echo "SECURITY WARNING: offline mode allows username impersonation before account registration."
  echo "Use strong account passwords, or enable Xbox Live authentication for public production."
fi
