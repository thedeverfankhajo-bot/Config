#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="${1:-$HOME/bedrock-network}"
ROOT="$(cd "$ROOT" && pwd)"
command -v tmux >/dev/null 2>&1 || {
  echo "tmux is required. Install it (e.g. apt install tmux) and retry." >&2
  exit 1
}
command -v java >/dev/null 2>&1 || { echo "Java 17+ is required." >&2; exit 1; }
if tmux has-session -t bedrock-network 2>/dev/null; then
  echo "A tmux session named bedrock-network is already running."
  echo "Attach with: tmux attach -t bedrock-network"
  exit 0
fi
tmux new-session -d -s bedrock-network -n lobby -c "$ROOT/lobby" "./start.sh --no-wizard"
tmux new-window -t bedrock-network -n roleplay -c "$ROOT/roleplay" "./start.sh --no-wizard"
tmux new-window -t bedrock-network -n proxy -c "$ROOT/proxy" "./start.sh"
tmux select-window -t bedrock-network:0
echo "Network started in tmux session bedrock-network."
echo "Attach: tmux attach -t bedrock-network"
echo "Windows: Ctrl+B then 0 (lobby), 1 (roleplay), 2 (proxy)."
echo "Stop backend consoles with 'stop'. Stop Waterdog from its console with Ctrl+C after backends are stopped."
