# QuotaPulse Real Apple Watch Guide

Language: English | [简体中文](REAL_WATCH.zh-Hans.md)

## 1. Prepare Apple Watch

1. Confirm the iPhone and Apple Watch are paired.
2. Keep iPhone, Apple Watch, and Mac on the same Wi-Fi when testing LAN access.
3. Open `QuotaPulse.xcodeproj` in Xcode.
4. Select the `QuotaPulse Watch App` scheme.
5. Select your Apple Watch as the destination, or select the Watch device under the paired iPhone.

If Xcode does not show an available watchOS device, first confirm the watch is paired in the iPhone Watch app, then check `Window > Devices and Simulators` in Xcode.

## 2. Signing and App Group

The repository uses placeholder signing identifiers by default. Replace them
with identifiers from your own Apple Developer account before running on
physical devices:

- Team: select your own Apple Developer Team
- Watch App bundle id: `com.example.quotapulse.watchkitapp`
- Widget bundle id: `com.example.quotapulse.watchkitapp.widget`
- App Group: `group.com.example.quotapulse`

Check these two targets in Xcode:

- `QuotaPulse Watch App`
- `QuotaPulse Widget`

Both targets need `Signing & Capabilities > App Groups` enabled with your own
App Group selected. If the App Group does not exist, let Xcode create it
automatically or create it manually in the Apple Developer account.

## 3. Start the Mac Backend

Run from the project root:

```sh
bash Backend/run_quotapulse_backend.sh
```

By default, the backend only listens on the Mac itself at `127.0.0.1`. To let a physical iPhone or Apple Watch reach the Mac over a trusted LAN, explicitly enable LAN listening:

```sh
QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
```

The script prints:

```text
QuotaPulse backend URL for Apple Watch: http://<mac-lan-ip>:8787
QuotaPulse backend token file: ~/.quotapulse/backend_token
```

On first launch, the token is saved to `~/.quotapulse/backend_token`. Later backend restarts reuse the same token so device configuration does not break.

## 4. Configure the Watch

Open QuotaPulse on Apple Watch:

1. Tap the gear button.
2. Set URL to the printed `http://<mac-lan-ip>:8787`, or your Tailscale/VPN/HTTPS tunnel URL.
3. Set Token to the token in `~/.quotapulse/backend_token`, or use the pairing JSON below.
4. Tap `Test Connection`.
5. After success, return to the main screen and tap `Refresh`.

A physical Apple Watch cannot use `http://127.0.0.1:8787` because that points to the watch itself, not the Mac. Do not send the backend token over untrusted Wi-Fi. Prefer Tailscale, VPN, or an HTTPS tunnel for remote access.

The Codex detail page shows a usage bar chart. The current Codex app-server only returns total daily tokens, so the chart shows totals. If a future API returns CLI / Uncategorized categories, the app can show stacked bars by category.

You can also paste pairing JSON:

```sh
bash Backend/run_quotapulse_backend.sh pairing
```

Paste the output `{"url":"...","token":"..."}` into the Watch settings page Pairing JSON field, then tap apply. The app fills URL/token and tests the connection.

The backend HTTP `/pairing` endpoint is disabled by default. If temporary debugging needs it, start with `QUOTAPULSE_ENABLE_PAIRING=1`; it only accepts loopback requests from the Mac.

## 5. Persistent Backend

To start the backend automatically when you log in to the Mac:

```sh
bash Backend/install_launchd.sh
```

The default install listens only on `127.0.0.1`, which is suitable for simulator and Mac-only checks. For physical iPhone or Apple Watch access through a trusted LAN or private VPN, install with LAN mode:

```sh
bash Backend/install_launchd.sh --lan
```

View logs:

```sh
tail -f ~/.quotapulse/logs/backend.out.log
tail -f ~/.quotapulse/logs/backend.err.log
```

Uninstall:

```sh
bash Backend/uninstall_launchd.sh
```

## 6. Pairing Information

Print the current URL/token:

```sh
bash Backend/print_pairing_payload.sh
```

It prints URL, token, and a JSON pairing payload. The current Watch flow can still be configured manually; future iPhone companion or QR pairing can reuse this payload.

## 7. Common Issues

- Run `bash Backend/run_quotapulse_backend.sh doctor` first to check port, Codex command, and backend listen state.
- `Backend unreachable`: check whether Mac and watch are on the same Wi-Fi, whether the URL is the Mac LAN IP, and whether macOS Firewall blocks Python or port `8787`.
- `Token rejected`: the watch token does not match `~/.quotapulse/backend_token`; copy it again.
- `Codex unavailable`: Codex CLI is not signed in on the Mac, or `codex app-server --stdio` is unavailable.
- Widget has no data: refresh successfully in the app first; widgets only read the latest successful cache.
- Notifications do not appear: check watch notification permission and whether `Low quota alerts` is enabled in settings.
- Widget data is stale: no successful refresh happened in the last 30 minutes; open the app to refresh manually or check the Mac backend.
