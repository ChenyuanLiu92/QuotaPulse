# QuotaPulse Developer Guide

Language: English | [简体中文](DEVELOPER_GUIDE.zh-Hans.md)

This guide is for people changing or debugging the QuotaPulse codebase.

## Project Shape

- `QuotaPulse/`: iPhone app entry point and iPhone-specific UI
- `QuotaPulse Watch App/`: watchOS app entry point, watch UI, and sync settings
- `QuotaPulse iOS Widget/`: iPhone home screen widget
- `QuotaPulse Widget/`: watchOS complication/widget
- `Shared/`: shared Swift models, networking, cache, settings, charts, localization, and WatchConnectivity sync
- `Backend/`: Python backend and shell scripts for running/installing it on macOS
- `Docs/`: user, developer, real-device, and networking documentation

## Runtime Architecture

QuotaPulse has three runtime pieces:

1. The Mac backend reads Codex usage through `codex app-server --stdio` and exposes a small HTTP API.
2. The iPhone app connects to the backend, validates the token, refreshes usage, and saves the latest snapshot.
3. The Apple Watch app receives snapshots from iPhone through WatchConnectivity and reads its local watch cache.

The watch should not require direct backend access in normal companion mode.

## Backend API

The backend exposes:

- `GET /health`
- `GET /v1/diagnostics`
- `GET /v1/providers/codex/usage`

`/health` is a minimal unauthenticated liveness check. Diagnostics and usage require the bearer token from `~/.quotapulse/backend_token`, unless `QUOTAPULSE_BACKEND_TOKEN` is explicitly provided.

Backend implementation lives in:

- `Backend/quotapulse_codex_backend.py`
- `Backend/run_quotapulse_backend.sh`
- `Backend/install_launchd.sh`
- `Backend/print_pairing_payload.sh`

## Networking Modes

Loopback mode is the default:

```sh
bash Backend/run_quotapulse_backend.sh
```

This binds to `127.0.0.1` and is suitable for the Mac and iOS simulator.

LAN/private VPN mode must be explicit:

```sh
QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
```

or for the LaunchAgent:

```sh
bash Backend/install_launchd.sh --lan
```

Use this only on a trusted LAN or private VPN such as Tailscale. Do not expose the backend directly through router port forwarding.

## iPhone Target Notes

The iPhone target uses an explicit `QuotaPulse/Info.plist` because physical device HTTP access to local/private network addresses needs app-level configuration.

Relevant keys:

- `NSAppTransportSecurity -> NSAllowsArbitraryLoadsInLocalNetworking`
- `NSLocalNetworkUsageDescription`

The Local Network usage string is localized through:

- `QuotaPulse/en.lproj/InfoPlist.strings`
- `QuotaPulse/zh-Hans.lproj/InfoPlist.strings`

## Watch Sync Notes

`Shared/PhoneWatchSyncService.swift` owns WatchConnectivity activation and message handling.

Important behavior:

- `WCSession.activate()` is asynchronous.
- Requests that need activation should wait for activation completion or timeout.
- Activation timeout must allow a later refresh to retry activation.
- The iPhone remains the source of backend credentials and fresh network data.

## Accessibility and Localization

Shared UI strings live in:

- `Shared/en.lproj/Localizable.strings`
- `Shared/zh-Hans.lproj/Localizable.strings`

When changing charts or controls, keep these requirements intact:

- Charts should expose key values to VoiceOver, not just chart names.
- Touch targets should stay at least 44x44 pt for interactive controls.
- Quota/detail text must tolerate Dynamic Type and Chinese localization without truncation.

## Verification

Run the backend checks:

```sh
PYTHONPYCACHEPREFIX=/tmp/quotapulse-pycache python3 -m py_compile Backend/quotapulse_codex_backend.py
bash -n Backend/run_quotapulse_backend.sh Backend/install_launchd.sh Backend/uninstall_launchd.sh Backend/print_pairing_payload.sh
```

Validate plists and strings:

```sh
plutil -lint QuotaPulse/Info.plist QuotaPulse/en.lproj/InfoPlist.strings QuotaPulse/zh-Hans.lproj/InfoPlist.strings "QuotaPulse Watch App/Info.plist"
plutil -lint "Shared/en.lproj/Localizable.strings" "Shared/zh-Hans.lproj/Localizable.strings"
```

Build iPhone and watch targets:

```sh
xcodebuild -project QuotaPulse.xcodeproj -scheme "QuotaPulse" -destination "generic/platform=iOS" CODE_SIGNING_ALLOWED=NO build-for-testing
xcodebuild -project QuotaPulse.xcodeproj -scheme "QuotaPulse Watch App" -destination "generic/platform=watchOS" CODE_SIGNING_ALLOWED=NO build-for-testing
```

For networking changes, test at least one physical iPhone path:

- Same Wi-Fi with Mac LAN IP
- Tailscale IP or MagicDNS hostname

## Manual Backend Checks

Health check:

```sh
curl -sS http://127.0.0.1:8787/health
```

Usage check:

```sh
curl -sS -H "Authorization: Bearer <token>" http://127.0.0.1:8787/v1/providers/codex/usage
```

Diagnostics:

```sh
curl -sS -H "Authorization: Bearer <token>" http://127.0.0.1:8787/v1/diagnostics
```
