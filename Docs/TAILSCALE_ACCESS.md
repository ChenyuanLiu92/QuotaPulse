# Tailscale Access Guide

Language: English | [简体中文](TAILSCALE_ACCESS.zh-Hans.md)

Use Tailscale when the iPhone may be on cellular data, a different Wi-Fi network, or another subnet. In that situation, a URL like `http://192.168.1.10:8787` is only valid while the phone can route to that LAN address.

Tailscale gives the Mac and iPhone a private network path. QuotaPulse still talks to the same Mac backend; only the address changes.

## When to Use This

Use Tailscale if:

- The Mac stays at home or in an office network.
- The iPhone often leaves that network.
- You do not want to expose the backend on the public internet.
- You want a stable private IP or hostname for the Mac.

Do not use router port forwarding for this backend unless you add stronger public-facing protection. The backend is designed for trusted local/private access, not direct internet exposure.

## Setup

1. Install Tailscale on the Mac.
2. Install Tailscale on the iPhone.
3. Sign in to the same Tailscale account on both devices.
4. Confirm the Mac appears in the iPhone Tailscale app.
5. Keep Tailscale connected on the iPhone.

Start the QuotaPulse backend on the Mac:

```sh
QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
```

Use the Mac's Tailscale IP in the iPhone app:

```text
http://<mac-tailscale-ip>:8787
```

If MagicDNS is enabled in Tailscale, you may use the Mac's Tailscale hostname instead:

```text
http://<mac-name>:8787
```

Then enter the token from:

```sh
cat ~/.quotapulse/backend_token
```

Tap `Test Connection`, then `Refresh`.

## Persistent Backend

For normal use, install the backend as a LaunchAgent in LAN/private VPN mode:

```sh
bash Backend/install_launchd.sh --lan
```

This writes `QUOTAPULSE_BACKEND_HOST=0.0.0.0` into the LaunchAgent plist so the backend is reachable through Tailscale after login.

Logs:

```sh
tail -f ~/.quotapulse/logs/backend.out.log
tail -f ~/.quotapulse/logs/backend.err.log
```

## URL Choice

Prefer this order:

1. Tailscale MagicDNS hostname, if stable in your setup.
2. Tailscale IP address.
3. LAN IP address only when the phone and Mac are on the same local network.

Do not use `127.0.0.1` on a physical iPhone. That address points to the iPhone, not the Mac.

## Security Model

With Tailscale, the backend remains private to devices in your tailnet. QuotaPulse still uses its own bearer token, so both network membership and the app token are required.

Keep these defaults:

- Keep `/pairing` disabled unless debugging locally.
- Keep the token out of screenshots and shared logs.
- Do not reuse the QuotaPulse token for other services.
- Recreate `~/.quotapulse/backend_token` if you believe it was exposed.

## Troubleshooting

If `Test Connection` fails:

1. Open the Tailscale app on iPhone and confirm it is connected.
2. Confirm the Mac is online in Tailscale.
3. Confirm the backend is running on the Mac.
4. Confirm the backend is listening in LAN/private VPN mode, not loopback-only mode.
5. Try the Tailscale IP instead of the MagicDNS hostname.
6. Check macOS Firewall for Python or port `8787`.

On the Mac, test the backend locally:

```sh
bash Backend/run_quotapulse_backend.sh doctor
curl -sS http://127.0.0.1:8787/health
```

From another device in the same tailnet, the equivalent URL should be:

```text
http://<mac-tailscale-ip>:8787/health
```

If local health succeeds but Tailscale health fails, the issue is routing, Tailscale state, host binding, or firewall. If both fail, debug the backend first.
