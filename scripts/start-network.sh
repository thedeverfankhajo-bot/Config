#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${1:-$HOME/bedrock-network}"
ROOT="$(cd "$ROOT" && pwd)"

command -v tmux >/dev/null 2>&1 || {
  echo "tmux is required. Install it (e.g. apt install tmux) and retry." >&2
  exit 1
}
command -v java >/dev/null 2>&1 || { echo "Java 17+ is required." >&2; exit 1; }

for node in lobby roleplay; do
  [[ -x "$ROOT/$node/start.sh" ]] || { echo "Missing $ROOT/$node/start.sh; run install.sh first." >&2; exit 1; }
done
[[ -x "$ROOT/proxy/start.sh" ]] || { echo "Missing $ROOT/proxy/start.sh; run install.sh first." >&2; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -x "$SCRIPT_DIR/configure-nethernet-ip.sh" ]]; then
  bash "$SCRIPT_DIR/configure-nethernet-ip.sh" "$ROOT"
fi

if tmux has-session -t bedrock-network 2>/dev/null; then
  echo "A tmux session named bedrock-network is already running."
  echo "Attach with: tmux attach -t bedrock-network"
  exit 0
fi

wait_for_ready() {
  local window="$1"
  local timeout="${STARTUP_TIMEOUT_SECONDS:-180}"
  local pane
  for ((second=0; second<timeout; second++)); do
    if ! tmux has-session -t bedrock-network 2>/dev/null; then
      echo "Network session exited while starting $window." >&2
      return 1
    fi
    pane="$(tmux capture-pane -p -t "bedrock-network:$window" -S -250 2>/dev/null || true)"
    if grep -Fq "Done (" <<<"$pane"; then
      echo "$window backend is ready."
      return 0
    fi
    sleep 1
  done
  echo "Timed out waiting for $window. Recent console output:" >&2
  tmux capture-pane -p -t "bedrock-network:$window" -S -80 >&2 || true
  return 1
}

cleanup() {
  tmux kill-session -t bedrock-network 2>/dev/null || true
}
trap cleanup ERR

echo "Starting Lobby and waiting for PocketMine readiness..."
tmux new-session -d -s bedrock-network -n lobby -c "$ROOT/lobby" "./start.sh --no-wizard"
wait_for_ready lobby

echo "Starting Roleplay and waiting for PocketMine readiness..."
tmux new-window -t bedrock-network -n roleplay -c "$ROOT/roleplay" "./start.sh --no-wizard"
wait_for_ready roleplay

echo "Starting WaterdogPE proxy..."
tmux new-window -t bedrock-network -n proxy -c "$ROOT/proxy" "./start.sh"
sleep 3
if ! tmux has-session -t bedrock-network 2>/dev/null; then
  echo "Network session exited while starting WaterdogPE." >&2
  exit 1
fi

tmux select-window -t bedrock-network:lobby
trap - ERR
echo "Network started successfully."
echo "Attach: tmux attach -t bedrock-network"
echo "Windows: Lobby, Roleplay and Proxy."
echo "Stop both PocketMine servers with 'stop' before stopping WaterdogPE."
