# QuotaPulse

Language: English | [简体中文](README.zh-Hans.md)

QuotaPulse is an iPhone + Apple Watch app for checking Codex quota and usage. It runs a small backend on the Mac where Codex CLI is signed in, then shows quota data on iPhone, Apple Watch, widgets, and complications.

## Features

- iPhone dashboard for Codex quota, usage charts, and remaining limits
- Apple Watch dashboard synced from the iPhone app through WatchConnectivity
- Backend URL/token configuration and connection diagnostics
- Manual refresh, startup refresh, cached stale data, and clear connection errors
- Low quota and critical quota notifications
- iPhone home screen widget and watchOS complication support
- Chinese and English localization

## Requirements

- macOS with Xcode
- iPhone plus paired Apple Watch, or iOS/watchOS simulators
- Codex CLI signed in on the Mac
- Python 3

## Quick Start: Same Network

Use this path when the Mac and iPhone are on the same trusted Wi-Fi or the same private VPN.

1. Start the backend on the Mac:

   ```sh
   QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
   ```

2. Copy the URL printed by the script, for example:

   ```text
   http://192.168.1.10:8787
   ```

3. Copy the backend token:

   ```sh
   cat ~/.quotapulse/backend_token
   ```

4. Open `QuotaPulse.xcodeproj` in Xcode, choose the `QuotaPulse` scheme, and run it on the iPhone.

5. In the iPhone app settings, enter the Mac backend URL and token, tap `Test Connection`, then return to the dashboard and tap `Refresh`.

6. Open the Apple Watch app after the iPhone refresh succeeds. The watch reads the latest cached quota from the iPhone.

For an iOS simulator, `http://127.0.0.1:8787` usually works. For a physical iPhone, `127.0.0.1` points to the phone itself, so use the Mac LAN IP or a private VPN address.

## Quick Start: Tailscale

Use this path when the iPhone may leave the Mac's local network.

1. Install and sign in to Tailscale on both the Mac and iPhone.

2. Start the backend so it accepts private network traffic:

   ```sh
   QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
   ```

3. In the iPhone app, use the Mac's Tailscale URL:

   ```text
   http://<mac-tailscale-ip>:8787
   ```

   If MagicDNS is enabled, a hostname such as `http://<mac-name>:8787` may also work.

4. Enter the token from `~/.quotapulse/backend_token`, tap `Test Connection`, then refresh.

For a persistent backend, install the LaunchAgent in LAN/private VPN mode:

```sh
bash Backend/install_launchd.sh --lan
```

See [Docs/TAILSCALE_ACCESS.md](Docs/TAILSCALE_ACCESS.md) for the full setup and troubleshooting notes.

## Documentation

- [Docs/README.md](Docs/README.md): documentation index
- [Docs/README.zh-Hans.md](Docs/README.zh-Hans.md): 中文文档索引
- [Docs/USER_GUIDE.md](Docs/USER_GUIDE.md): user setup, daily use, and troubleshooting
- [Docs/DEVELOPER_GUIDE.md](Docs/DEVELOPER_GUIDE.md): architecture, targets, scripts, and verification
- [Docs/DEPLOYMENT.md](Docs/DEPLOYMENT.md): open-source release, iPhone/watch distribution, and backend DMG packaging
- [Docs/TAILSCALE_ACCESS.md](Docs/TAILSCALE_ACCESS.md): using Tailscale when iPhone and Mac are not on the same LAN
- [Docs/IPHONE_COMPANION.md](Docs/IPHONE_COMPANION.md): iPhone as the primary network client for Apple Watch sync
- [Docs/REAL_WATCH.md](Docs/REAL_WATCH.md): real Apple Watch setup notes
- [Backend/README.md](Backend/README.md): backend API, LaunchAgent, environment variables, and debugging
- [CONTRIBUTING.md](CONTRIBUTING.md): contribution and signing setup notes
- [SECURITY.md](SECURITY.md): security reporting and sensitive-data handling
- [LICENSE](LICENSE): MIT license

## Security Notes

- The backend is intended for trusted local or private VPN access.
- By default, the backend listens on `127.0.0.1`; physical device access requires explicit LAN/private VPN mode.
- The iPhone app stores the backend token in Keychain.
- The Watch app does not need the backend URL/token in companion mode.
- Do not expose the backend directly to the public internet. Prefer Tailscale, another private VPN, or a protected HTTPS tunnel.
- Keep HTTP `/pairing` disabled except for local debugging.

## Development Checks

```sh
PYTHONPYCACHEPREFIX=/tmp/quotapulse-pycache python3 -m py_compile Backend/quotapulse_codex_backend.py
bash -n Backend/run_quotapulse_backend.sh Backend/install_launchd.sh Backend/uninstall_launchd.sh Backend/print_pairing_payload.sh
plutil -lint "Shared/en.lproj/Localizable.strings" "Shared/zh-Hans.lproj/Localizable.strings"
xcodebuild -project QuotaPulse.xcodeproj -scheme "QuotaPulse" -destination "generic/platform=iOS" CODE_SIGNING_ALLOWED=NO build-for-testing
xcodebuild -project QuotaPulse.xcodeproj -scheme "QuotaPulse Watch App" -destination "generic/platform=watchOS" CODE_SIGNING_ALLOWED=NO build-for-testing
```

## Status

QuotaPulse currently focuses on Codex. Claude Code support is intentionally hidden/reserved for future development.
