# iPhone Companion Mode

Language: English | [简体中文](IPHONE_COMPANION.zh-Hans.md)

QuotaPulse now treats the iPhone app as the primary network client. The Apple Watch app reads quota data synced from the phone, so the watch does not need direct access to the Mac mini backend.

## Flow

1. Run the backend on the Mac mini. It listens on `127.0.0.1` by default; set `QUOTAPULSE_BACKEND_HOST=0.0.0.0` only when exposing it to a trusted private network.
2. Make the backend reachable from iPhone through your chosen private path, such as Tailscale, VPN, or Cloudflare Tunnel.
3. Open QuotaPulse on iPhone.
4. Enter the backend URL and token in settings.
5. Tap Test Connection, then Refresh.
6. Open QuotaPulse on Apple Watch. It will request the latest cached quota from iPhone.

## Behavior

- iPhone refreshes the backend directly and saves the latest successful snapshot.
- iPhone pushes each successful snapshot to Apple Watch through WatchConnectivity.
- Apple Watch shows the last synced snapshot when iPhone is unavailable and marks it stale through the existing cache metadata.
- iPhone home screen widgets read the iPhone cache.
- Watch complications read the watch cache after sync.

## Recommended Remote URL

Use a stable HTTPS URL when possible. For VPN-only access, a Tailscale MagicDNS or private VPN hostname is fine as long as the iPhone can reach it.

Keep `/pairing` disabled on the backend unless you are pairing locally. The iPhone app only needs the backend URL and bearer token.
Do not send the bearer token over untrusted Wi-Fi; prefer Tailscale, VPN, or an HTTPS tunnel for remote access.
