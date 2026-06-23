# QuotaPulse User Guide

Language: English | [简体中文](USER_GUIDE.zh-Hans.md)

This guide is for installing and using QuotaPulse on an iPhone and paired Apple Watch.

## What You Need

- A Mac where Codex CLI is installed and signed in
- An iPhone running the QuotaPulse app
- An Apple Watch paired to that iPhone, if you want watch display or complications
- A network path from the iPhone to the Mac backend

QuotaPulse does not read Codex data directly on the iPhone. The Mac backend reads local Codex account data, and the iPhone app connects to that backend.

## Start the Backend

From the project directory on the Mac:

```sh
QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
```

The script prints a backend URL and creates a token file:

```text
~/.quotapulse/backend_token
```

Use `0.0.0.0` only on a trusted LAN or private VPN. If you only use the iOS simulator, the default loopback mode is enough:

```sh
bash Backend/run_quotapulse_backend.sh
```

## Configure the iPhone App

Open QuotaPulse on iPhone and go to settings.

Set `URL` to the address the iPhone can reach:

- Same Wi-Fi: `http://<mac-lan-ip>:8787`
- Tailscale: `http://<mac-tailscale-ip>:8787`
- Tailscale MagicDNS: `http://<mac-name>:8787`
- iOS simulator: `http://127.0.0.1:8787`

Set `Token` to the value from:

```sh
cat ~/.quotapulse/backend_token
```

Then tap `Test Connection`. After it succeeds, return to the dashboard and tap `Refresh`.

## Configure Apple Watch

The watch normally does not need its own backend URL. The iPhone is the primary network client:

1. Refresh successfully on iPhone.
2. Open QuotaPulse on Apple Watch.
3. The watch requests the latest saved snapshot from the iPhone.

When the phone is temporarily unavailable, the watch continues showing the last synced snapshot and marks it stale through the existing cache metadata.

## Same Network Setup

Use the Mac LAN IP only when the iPhone and Mac are on the same trusted network.

Example:

```text
http://192.168.1.10:8787
```

Common mistakes:

- Do not use `127.0.0.1` on a physical iPhone. That points to the iPhone itself.
- Make sure the backend was started with `QUOTAPULSE_BACKEND_HOST=0.0.0.0`.
- Check that macOS Firewall allows the backend process or port `8787`.
- Avoid public or untrusted Wi-Fi because the backend token is sent with requests.

## Different Network Setup

If the iPhone uses cellular data or moves to another Wi-Fi, the Mac LAN IP usually stops working. Use a private network overlay such as Tailscale.

Recommended path:

1. Install Tailscale on Mac and iPhone.
2. Sign in to the same Tailscale account.
3. Keep Tailscale connected on iPhone.
4. Use the Mac's Tailscale IP or MagicDNS name in QuotaPulse.

Full details are in [TAILSCALE_ACCESS.md](TAILSCALE_ACCESS.md).

## Run the Backend at Login

Install the LaunchAgent:

```sh
bash Backend/install_launchd.sh --lan
```

This starts the backend when you log in and listens on `0.0.0.0`, which works for trusted LAN/private VPN access.

Check logs:

```sh
tail -f ~/.quotapulse/logs/backend.out.log
tail -f ~/.quotapulse/logs/backend.err.log
```

Uninstall:

```sh
bash Backend/uninstall_launchd.sh
```

## Troubleshooting

Run the backend doctor:

```sh
bash Backend/run_quotapulse_backend.sh doctor
```

`Backend unreachable` usually means the URL is not reachable from the iPhone. Check the Mac IP, Tailscale status, firewall, and whether the backend is listening on `0.0.0.0`.

`Token rejected` means the token in the app does not match `~/.quotapulse/backend_token`.

`Codex unavailable` means Codex CLI is not signed in or `codex app-server --stdio` is not available in the backend environment.

Widget or complication data appears only after at least one successful app refresh.
