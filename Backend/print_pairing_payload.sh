#!/usr/bin/env bash
set -euo pipefail

STATE_DIR="${QUOTAPULSE_STATE_DIR:-$HOME/.quotapulse}"
TOKEN_FILE="${QUOTAPULSE_BACKEND_TOKEN_FILE:-$STATE_DIR/backend_token}"
PORT="${QUOTAPULSE_BACKEND_PORT:-8787}"
HOST="${QUOTAPULSE_BACKEND_HOST:-127.0.0.1}"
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

if [[ "$HOST" == "0.0.0.0" || "$HOST" == "::" ]]; then
  if [[ -z "$LAN_IP" ]]; then
    echo "Could not detect Mac LAN IP." >&2
    exit 1
  fi
  URL="http://$LAN_IP:$PORT"
elif [[ "$HOST" == "localhost" || "$HOST" == "::1" || "$HOST" == 127.* ]]; then
  URL="http://127.0.0.1:$PORT"
else
  URL="http://$HOST:$PORT"
fi

if [[ -z "$URL" ]]; then
  echo "Could not detect Mac LAN IP." >&2
  exit 1
fi

if [[ ! -f "$TOKEN_FILE" ]]; then
  mkdir -p "$STATE_DIR"
  TOKEN="$(python3 -c 'import secrets; print(secrets.token_urlsafe(24))')"
  umask 077
  printf '%s\n' "$TOKEN" > "$TOKEN_FILE"
else
  TOKEN="$(<"$TOKEN_FILE")"
fi

echo "QuotaPulse URL: $URL"
echo "QuotaPulse token: $TOKEN"
echo
echo "Pairing payload:"
URL="$URL" TOKEN="$TOKEN" python3 -c 'import json, os; print(json.dumps({"url": os.environ["URL"], "token": os.environ["TOKEN"]}, separators=(",", ":")))'
