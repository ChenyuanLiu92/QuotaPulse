#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${1:-}"

if [[ -z "$VERSION" ]]; then
  VERSION="$(git -C "$ROOT_DIR" describe --tags --always --dirty 2>/dev/null || date +%Y%m%d)"
fi

if ! command -v hdiutil >/dev/null 2>&1; then
  echo "hdiutil is required and is only available on macOS." >&2
  exit 69
fi

DIST_DIR="$ROOT_DIR/dist"
STAGE_DIR="$DIST_DIR/QuotaPulse-Backend-$VERSION"
DMG_PATH="$DIST_DIR/QuotaPulse-Backend-$VERSION.dmg"

rm -rf "$STAGE_DIR" "$DMG_PATH"
mkdir -p "$STAGE_DIR" "$DIST_DIR"

cp "$ROOT_DIR/README.md" "$STAGE_DIR/"
cp "$ROOT_DIR/README.zh-Hans.md" "$STAGE_DIR/"
cp "$ROOT_DIR/CONTRIBUTING.md" "$STAGE_DIR/"
cp "$ROOT_DIR/CONTRIBUTING.zh-Hans.md" "$STAGE_DIR/"
cp "$ROOT_DIR/SECURITY.md" "$STAGE_DIR/"
cp "$ROOT_DIR/SECURITY.zh-Hans.md" "$STAGE_DIR/"
cp -R "$ROOT_DIR/Backend" "$STAGE_DIR/"
cp -R "$ROOT_DIR/Docs" "$STAGE_DIR/"

if [[ -f "$ROOT_DIR/LICENSE" ]]; then
  cp "$ROOT_DIR/LICENSE" "$STAGE_DIR/"
fi

find "$STAGE_DIR" -name ".DS_Store" -delete
find "$STAGE_DIR" -name "__pycache__" -type d -prune -exec rm -rf {} +
find "$STAGE_DIR" -name "*.pyc" -delete

cat > "$STAGE_DIR/QUICKSTART.txt" <<'TXT'
QuotaPulse Backend Quick Start

This DMG contains the Mac-side backend scripts and documentation. It does not
install the iPhone or Apple Watch app.

1. Copy this folder to a local directory, or run commands from the mounted DMG.
2. Make sure Codex CLI is installed and signed in on this Mac.
3. Start the backend:

   bash Backend/run_quotapulse_backend.sh

4. For trusted LAN/private VPN access from a physical iPhone:

   QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh

5. For a persistent LaunchAgent:

   bash Backend/install_launchd.sh --lan

Read README.md, README.zh-Hans.md, CONTRIBUTING.md, SECURITY.md, and Docs/
for full setup notes.
TXT

hdiutil create \
  -volname "QuotaPulse Backend $VERSION" \
  -srcfolder "$STAGE_DIR" \
  -ov \
  -format UDZO \
  "$DMG_PATH"

echo "Created: $DMG_PATH"
