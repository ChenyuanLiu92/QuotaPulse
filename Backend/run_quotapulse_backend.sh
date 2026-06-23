#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PORT="${QUOTAPULSE_BACKEND_PORT:-8787}"
HOST="${QUOTAPULSE_BACKEND_HOST:-127.0.0.1}"
TOKEN="${QUOTAPULSE_BACKEND_TOKEN:-}"
STATE_DIR="${QUOTAPULSE_STATE_DIR:-$HOME/.quotapulse}"
TOKEN_FILE="${QUOTAPULSE_BACKEND_TOKEN_FILE:-$STATE_DIR/backend_token}"
COMMAND="${1:-start}"
CODEX_BIN="${QUOTAPULSE_CODEX_BIN:-codex}"

if [[ "$COMMAND" == "start" ]] && command -v lsof >/dev/null 2>&1; then
  LISTENER_PIDS="$(lsof -tiTCP:"$PORT" -sTCP:LISTEN 2>/dev/null || true)"
  if [[ -n "$LISTENER_PIDS" ]]; then
    echo "QuotaPulse backend port $PORT is already in use." >&2
    echo "Existing listener PID(s): $LISTENER_PIDS" >&2
    echo "If this is an old QuotaPulse backend, stop it with: kill $LISTENER_PIDS" >&2
    echo "Or start on another port: QUOTAPULSE_BACKEND_PORT=8788 bash Backend/run_quotapulse_backend.sh" >&2
    exit 48
  fi
fi

if [[ -z "$TOKEN" ]]; then
  if [[ -f "$TOKEN_FILE" ]]; then
    TOKEN="$(<"$TOKEN_FILE")"
  else
    mkdir -p "$STATE_DIR"
    TOKEN="$(python3 -c 'import secrets; print(secrets.token_urlsafe(24))')"
    umask 077
    printf '%s\n' "$TOKEN" > "$TOKEN_FILE"
  fi
fi
LAN_IP="$(
  for interface in en0 en1 en2 en3 en4 en5 en6 en7 en8 en9 en10 en11; do
    candidate="$(ipconfig getifaddr "$interface" 2>/dev/null || true)"
    if [[ -n "$candidate" && "$candidate" != 127.* && "$candidate" != 169.254.* ]]; then
      printf '%s\n' "$candidate"
      exit 0
    fi
  done
  ifconfig 2>/dev/null | awk '/inet / && $2 !~ /^127\./ && $2 !~ /^169\.254\./ { print $2; exit }'
)"

export QUOTAPULSE_BACKEND_TOKEN="$TOKEN"

if [[ "$HOST" == "0.0.0.0" || "$HOST" == "::" ]]; then
  if [[ -n "$LAN_IP" ]]; then
    WATCH_URL="http://$LAN_IP:$PORT"
  else
    WATCH_URL="http://<mac-lan-ip>:$PORT"
  fi
elif [[ "$HOST" == "localhost" || "$HOST" == "::1" || "$HOST" == 127.* ]]; then
  WATCH_URL="http://127.0.0.1:$PORT"
else
  WATCH_URL="http://$HOST:$PORT"
fi

case "$COMMAND" in
  start)
    echo "QuotaPulse backend URL for Apple Watch: $WATCH_URL"
    if [[ "$HOST" == "127."* || "$HOST" == "localhost" || "$HOST" == "::1" ]]; then
      echo "QuotaPulse backend is listening on loopback only."
      echo "For trusted LAN access, run: QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh"
    fi
    echo "QuotaPulse backend token file: $TOKEN_FILE"
    echo "Print pairing JSON: bash Backend/run_quotapulse_backend.sh pairing"
    python3 "$SCRIPT_DIR/quotapulse_codex_backend.py"
    ;;
  status|doctor)
    echo "QuotaPulse backend doctor"
    echo "URL: $WATCH_URL"
    echo "Host: $HOST"
    echo "Port: $PORT"
    echo "Token file: $TOKEN_FILE"
    echo "Token configured: yes"
    if command -v "$CODEX_BIN" >/dev/null 2>&1; then
      echo "Codex command: $(command -v "$CODEX_BIN")"
    else
      echo "Codex command: missing"
    fi
    if command -v lsof >/dev/null 2>&1 && lsof -tiTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
      echo "Backend listener: running"
    else
      echo "Backend listener: not running"
    fi
    ;;
  pairing)
    echo "{\"url\":\"$WATCH_URL\",\"token\":\"$TOKEN\"}"
    ;;
  *)
    echo "Usage: bash Backend/run_quotapulse_backend.sh [start|status|doctor|pairing]" >&2
    exit 64
    ;;
esac
