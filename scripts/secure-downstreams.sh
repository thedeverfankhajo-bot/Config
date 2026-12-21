#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${1:-$HOME/bedrock-network}"
MODE="${2:-false}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

for node in lobby roleplay; do
  [[ -d "$ROOT/$node" ]] || { echo "Missing backend directory: $ROOT/$node" >&2; exit 1; }
  [[ -f "$ROOT/$node/server.properties" ]] || { echo "Missing $ROOT/$node/server.properties; run install.sh first." >&2; exit 1; }
done

bash "$SCRIPT_DIR/set-xbox-auth.sh" "$ROOT" "$MODE"
