#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLIST_PATH="$HOME/Library/LaunchAgents/com.quotapulse.backend.plist"
LOG_DIR="$HOME/.quotapulse/logs"
HOST="127.0.0.1"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --lan)
      HOST="0.0.0.0"
      shift
      ;;
    --host)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "Usage: bash Backend/install_launchd.sh [--lan | --host <host>]" >&2
        exit 64
      fi
      HOST="$2"
      shift 2
      ;;
    -h|--help)
      echo "Usage: bash Backend/install_launchd.sh [--lan | --host <host>]"
      echo
      echo "Default host: 127.0.0.1"
      echo "Use --lan to listen on 0.0.0.0 for trusted LAN/private VPN access."
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      echo "Usage: bash Backend/install_launchd.sh [--lan | --host <host>]" >&2
      exit 64
      ;;
  esac
done

if [[ ! "$HOST" =~ ^[A-Za-z0-9_.:-]+$ ]]; then
  echo "Invalid host: $HOST" >&2
  echo "Use a hostname or IP address without spaces or XML special characters." >&2
  exit 64
fi

mkdir -p "$(dirname "$PLIST_PATH")" "$LOG_DIR"

cat > "$PLIST_PATH" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>com.quotapulse.backend</string>
	<key>ProgramArguments</key>
	<array>
		<string>/bin/bash</string>
		<string>$SCRIPT_DIR/run_quotapulse_backend.sh</string>
	</array>
	<key>EnvironmentVariables</key>
	<dict>
		<key>QUOTAPULSE_BACKEND_HOST</key>
		<string>$HOST</string>
	</dict>
	<key>RunAtLoad</key>
	<true/>
	<key>KeepAlive</key>
	<true/>
	<key>StandardOutPath</key>
	<string>$LOG_DIR/backend.out.log</string>
	<key>StandardErrorPath</key>
	<string>$LOG_DIR/backend.err.log</string>
	<key>WorkingDirectory</key>
	<string>$(cd "$SCRIPT_DIR/.." && pwd)</string>
</dict>
</plist>
PLIST

launchctl bootout "gui/$(id -u)" "$PLIST_PATH" >/dev/null 2>&1 || true
launchctl bootstrap "gui/$(id -u)" "$PLIST_PATH"
launchctl enable "gui/$(id -u)/com.quotapulse.backend"

echo "Installed QuotaPulse backend LaunchAgent:"
echo "$PLIST_PATH"
echo
echo "Listening host:"
echo "$HOST"
if [[ "$HOST" == "127."* || "$HOST" == "localhost" || "$HOST" == "::1" ]]; then
  echo
  echo "This LaunchAgent is reachable from this Mac only."
  echo "For trusted LAN/private VPN access from a physical iPhone or Apple Watch, reinstall with:"
  echo "bash Backend/install_launchd.sh --lan"
fi
echo
echo "Logs:"
echo "$LOG_DIR/backend.out.log"
echo "$LOG_DIR/backend.err.log"
echo
echo "Token file:"
echo "$HOME/.quotapulse/backend_token"
echo
echo "Pairing JSON:"
echo "bash Backend/run_quotapulse_backend.sh pairing"
