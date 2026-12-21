#!/usr/bin/env bash
set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT="${1:-$HOME/bedrock-network}"
ROOT="$(mkdir -p "$ROOT" && cd "$ROOT" && pwd)"

need() {
  command -v "$1" >/dev/null 2>&1 || { echo "Missing required command: $1" >&2; exit 1; }
}
for tool in curl tar unzip python3 sha256sum find zip; do need "$tool"; done
command -v java >/dev/null 2>&1 || { echo "Java 17+ is required for WaterdogPE." >&2; exit 1; }
JAVA_MAJOR="$(java -version 2>&1 | sed -nE 's/.*version "([0-9]+).*/\1/p' | head -n1)"
if [[ -z "$JAVA_MAJOR" || "$JAVA_MAJOR" -lt 17 ]]; then
  echo "WaterdogPE requires Java 17 or newer. Detected: ${JAVA_MAJOR:-unknown}" >&2
  exit 1
fi

install_pmmp() {
  local node="$1"
  local php_archive="$node/.php-runtime.tar.gz"
  mkdir -p "$node"
  if [[ ! -x "$node/start.sh" || ! -x "$node/bin/php7/bin/php" || ! -s "$node/PocketMine-MP.phar" ]]; then
    echo "Installing Axolotl-PM 5.53.0 (PocketMine API 5 compatible) into $node"
    curl -fL --retry 5 --retry-delay 4 "https://github.com/axolotl-pm/PHP-Binaries/releases/download/pm5-php-8.4-latest/PHP-8.4-Linux-x86_64-PM5.tar.gz" -o "$php_archive"
    echo "603bb1178cdcb95de2fb70da5d9130db6e61d792b3c40be6d367bc983b80fb09  $php_archive" | sha256sum -c -
    tar -xzf "$php_archive" -C "$node"
    rm -f "$php_archive"
    curl -fL --retry 5 --retry-delay 4 "https://github.com/axolotl-pm/PocketMine-MP/releases/download/5.53.0/PocketMine-MP.phar" -o "$node/PocketMine-MP.phar"
    echo "b10e85ef153927a1170aad5aedc224b754a0eda07fad15f9aaed0f3bd33e4b36  $node/PocketMine-MP.phar" | sha256sum -c -
    curl -fL --retry 5 --retry-delay 4 "https://github.com/axolotl-pm/PocketMine-MP/releases/download/5.53.0/start.sh" -o "$node/start.sh"
    echo "99351e73c52829d2f44ddd2d810baf5616928a923aa82438ba7128b89012bb72  $node/start.sh" | sha256sum -c -
    chmod +x "$node/start.sh" "$node/bin/php7/bin/php"
    "$node/bin/php7/bin/php" -v >/dev/null
  fi
  [[ -x "$node/start.sh" && -x "$node/bin/php7/bin/php" && -s "$node/PocketMine-MP.phar" ]] || {
    echo "Axolotl-PM runtime installation is incomplete in $node" >&2
    exit 1
  }
  mkdir -p "$node/plugins/NetworkSuite"
}

build_networksuite() {
  local node="$1"
  local php_bin
  php_bin="$(find "$node/bin" -type f \( -name php -o -name php.exe \) -print -quit)"
  [[ -n "$php_bin" ]] || { echo "Could not locate PocketMine bundled PHP in $node/bin" >&2; exit 1; }
  "$php_bin" -d phar.readonly=0 "$REPO_ROOT/scripts/build-phar.php" \
    "$REPO_ROOT/plugins-src/NetworkSuite" "$node/plugins/NetworkSuite.phar"
}

download_plugin() {
  local id="$1"
  local dest="$2"
  local url="https://plugins.vanillamine.com/get/$id"
  local expected
  case "$id" in
    WDPEPMTransfer) expected="256490f35d01930ce7a0c2f71e736de3fa00684c3ee9358fbc9df61315f128d1" ;;
    MultiWorld) expected="6292a9fb112474a3a1b86ae2146dc63532dad9b2d89a0e31a2d2d19b3cc993e7" ;;
    *) echo "No pinned SHA-256 is defined for plugin: $id" >&2; exit 1 ;;
  esac
  curl -fL --retry 3 --retry-delay 2 "$url" -o "$dest"
  [[ -s "$dest" ]] || { echo "Empty plugin download: $id" >&2; exit 1; }
  printf '%s  %s\n' "$expected" "$dest" | sha256sum -c -
}

write_properties() {
  local node="$1"
  local port="$2"
  local motd="$3"
  local gamemode="$4"
  local difficulty="$5"
  cat > "$node/server.properties" <<EOF
# Backend is intentionally loopback-only; connect through WaterdogPE.
motd=$motd
server-port=$port
server-ip=127.0.0.1
level-name=world
max-players=60
white-list=false
announce-player-achievements=false
spawn-protection=0
gamemode=$gamemode
force-gamemode=true
difficulty=$difficulty
view-distance=8
tick-distance=4
player-idle-timeout=0
max-threads=4
enable-query=false
enable-ipv6=false
xbox-auth=false
allow-flight=false
EOF
}

bootstrap_node() {
  local node="$1"
  local fifo="$node/.bootstrap-console"
  local log="$node/bootstrap.log"
  rm -f "$fifo"
  mkfifo "$fifo"
  exec 9<>"$fifo"
  (cd "$node" && ./start.sh --no-wizard < "$fifo" > "$log" 2>&1) &
  local pid=$!
  local ready=0
  for _ in $(seq 1 150); do
    if grep -q "Done (" "$log" 2>/dev/null; then ready=1; break; fi
    if ! kill -0 "$pid" 2>/dev/null; then break; fi
    sleep 1
  done
  if [[ "$ready" -eq 1 ]]; then
    printf 'stop\n' >&9
    wait "$pid" || true
  else
    echo "PocketMine bootstrap did not reach ready state in $node. Last log lines:" >&2
    tail -n 50 "$log" >&2 || true
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
    exec 9>&-
    rm -f "$fifo"
    return 1
  fi
  exec 9>&-
  rm -f "$fifo"
}

echo "Installing two PocketMine-MP backend nodes..."
install_pmmp "$ROOT/lobby"
install_pmmp "$ROOT/roleplay"

echo "Building NetworkSuite plugin..."
build_networksuite "$ROOT/lobby"
build_networksuite "$ROOT/roleplay"

echo "Installing Waterdog transfer plugin on both backend nodes..."
download_plugin WDPEPMTransfer "$ROOT/lobby/plugins/WDPEPMTransfer.phar"
download_plugin WDPEPMTransfer "$ROOT/roleplay/plugins/WDPEPMTransfer.phar"

echo "Installing MultiWorld on the roleplay node..."
download_plugin MultiWorld "$ROOT/roleplay/plugins/MultiWorld.phar"
# Both third-party plugin hashes are checked inside download_plugin().

write_properties "$ROOT/lobby" 19133 "Bedrock Network | Lobby" 2 0
write_properties "$ROOT/roleplay" 19134 "Bedrock Network | Roleplay" 0 1

echo "Downloading WaterdogPE release..."
mkdir -p "$ROOT/proxy"
release_json="$(mktemp)"
curl -fsSL https://api.github.com/repos/WaterdogPE/WaterdogPE/releases/latest -o "$release_json"
read -r waterdog_url waterdog_sha256 < <(python3 - "$release_json" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as f:
    release = json.load(f)
assets = release.get("assets", [])
jars = [a for a in assets if a.get("name", "").lower() == "waterdog.jar"]
if not jars:
    raise SystemExit("No WaterdogPE Waterdog.jar release asset found.")
asset = jars[0]
digest = asset.get("digest", "")
if not digest.startswith("sha256:"):
    raise SystemExit("WaterdogPE release does not publish a SHA-256 digest.")
print(asset["browser_download_url"], digest.split(":", 1)[1])
PY
)
rm -f "$release_json"
curl -fL --retry 5 --retry-delay 4 "$waterdog_url" -o "$ROOT/proxy/Waterdog.jar"
[[ -s "$ROOT/proxy/Waterdog.jar" ]] || { echo "Waterdog.jar download is empty." >&2; exit 1; }
echo "$waterdog_sha256  $ROOT/proxy/Waterdog.jar" | sha256sum -c -

cp "$REPO_ROOT/config/waterdog/config.yml" "$ROOT/proxy/config.yml"
cat > "$ROOT/proxy/start.sh" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "$0")"
exec java -Xms512M -Xmx2G -Dio.netty.tryReflectionSetAccessible=true --add-opens java.base/jdk.internal.misc=ALL-UNNAMED -jar Waterdog.jar
EOF
chmod +x "$ROOT/proxy/start.sh"

echo "Generating PocketMine default config files (first start/clean stop)..."
bootstrap_node "$ROOT/lobby"
bootstrap_node "$ROOT/roleplay"

# PMMP reads plugin configuration from plugin_data/<PluginName>/config.yml,
# not from the source plugin directory. Override the defaults generated at bootstrap.
mkdir -p "$ROOT/lobby/plugin_data/NetworkSuite" "$ROOT/roleplay/plugin_data/NetworkSuite"
cp "$REPO_ROOT/config/lobby/network-suite.yml" "$ROOT/lobby/plugin_data/NetworkSuite/config.yml"
cp "$REPO_ROOT/config/roleplay/network-suite.yml" "$ROOT/roleplay/plugin_data/NetworkSuite/config.yml"

echo "Applying proxy-backend security settings..."
bash "$REPO_ROOT/scripts/secure-downstreams.sh" "$ROOT"

# The generated runtime pack is self-contained: copy the launch/auth/network scripts into it.
mkdir -p "$ROOT/scripts"
install -m 0755 "$REPO_ROOT/scripts/start-network.sh" "$ROOT/scripts/start-network.sh"
install -m 0755 "$REPO_ROOT/scripts/set-xbox-auth.sh" "$ROOT/scripts/set-xbox-auth.sh"
install -m 0755 "$REPO_ROOT/scripts/configure-nethernet-ip.sh" "$ROOT/scripts/configure-nethernet-ip.sh"

cat > "$ROOT/START-HERE.txt" <<'EOF'
Bedrock Network runtime directory
=================================
The commands below assume the runtime is installed at $HOME/bedrock-network.
If you chose another install directory, replace that path in every command.

1) Public ports: TCP 19132 (NetherNet signaling), UDP 19132 (legacy RakNet),
   UDP 19135 (NetherNet media). Keep backend UDP 19133/19134 private.
2) NetherNet is enabled for Bedrock 1.26.60+. On first launch the script tries
   to detect your public IPv4 and configures the advertised ICE address.
   If your VPS is behind NAT, set PUBLIC_IP to the reachable public address.
3) Xbox Live authentication is OFF by default. Enable it with:
   bash "$HOME/bedrock-network/scripts/set-xbox-auth.sh" "$HOME/bedrock-network" true
   Disable it with the same command and false.
4) Start with: bash "$HOME/bedrock-network/scripts/start-network.sh" "$HOME/bedrock-network"
5) Add the proxy public IP and port 19132 to Bedrock clients.
Offline mode cannot verify ownership of an unused Gamertag; enable Xbox Live for public production.
Stop Lobby and Roleplay with 'stop' in their consoles before stopping WaterdogPE.
EOF

echo
echo "Installation completed in: $ROOT"
echo "Start with: bash \"$ROOT/scripts/start-network.sh\" \"$ROOT\""
echo "Runtime size: $(du -sh "$ROOT" | cut -f1)"
