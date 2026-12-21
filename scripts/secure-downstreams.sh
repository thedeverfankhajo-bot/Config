#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="${1:-$HOME/bedrock-network}"
for node in lobby roleplay; do
  dir="$ROOT/$node"
  [[ -d "$dir" ]] || { echo "Missing backend directory: $dir" >&2; exit 1; }
  props="$dir/server.properties"
  [[ -f "$props" ]] || { echo "Missing $props; run install.sh first." >&2; exit 1; }
  set_prop() {
    local key="$1" value="$2"
    if grep -qE "^$key=" "$props"; then
      sed -i "s|^$key=.*|$key=$value|" "$props"
    else
      printf '%s=%s\n' "$key" "$value" >> "$props"
    fi
  }
  set_prop server-ip 127.0.0.1
  set_prop xbox-auth false
  set_prop enable-query false
  set_prop enable-ipv6 false

  pocketmine="$dir/pocketmine.yml"
  [[ -f "$pocketmine" ]] || { echo "Missing $pocketmine. Start/stop PocketMine once before securing backend settings." >&2; exit 1; }
  python3 - "$pocketmine" <<'PY'
import pathlib, re, sys
path = pathlib.Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
pattern = re.compile(r"(?m)^(\s*)verify-xuid\s*:\s*[^\n]*$")
match = pattern.search(text)
if match:
    indent = match.group(1)
    text = pattern.sub(indent + "verify-xuid: false", text, count=1)
else:
    player = re.search(r"(?m)^player\s*:\s*(?:#.*)?$", text)
    if player:
        insert_at = player.end()
        text = text[:insert_at] + "\n  verify-xuid: false" + text[insert_at:]
    else:
        text = text.rstrip() + "\n\nplayer:\n  verify-xuid: false\n"
path.write_text(text, encoding="utf-8")
PY
done
echo "Backends locked to loopback; xbox-auth=false; player.verify-xuid=false."
