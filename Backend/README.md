# QuotaPulse Codex Backend

Language: English | [简体中文](README.zh-Hans.md)

QuotaPulse reads Codex usage through a small local backend that runs on the Mac where Codex is signed in. The Watch app calls this backend over HTTP.

## Start

```sh
bash Backend/run_quotapulse_backend.sh
```

The backend listens on `127.0.0.1:8787` by default and serves:

- `GET /health`
- `GET /v1/providers/codex/usage`
- `GET /v1/diagnostics`

`/health` is a minimal unauthenticated liveness check. `/v1/diagnostics` and
`/v1/providers/codex/usage` require the backend bearer token.

To expose the backend to a trusted LAN or private VPN, opt in explicitly:

```sh
QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
```

`GET /pairing` is disabled by default because it returns the backend token. Enable it only for local debugging with `QUOTAPULSE_ENABLE_PAIRING=1`; when enabled, it only accepts loopback clients.

When `QUOTAPULSE_BACKEND_TOKEN` is omitted, `run_quotapulse_backend.sh` creates and reuses `~/.quotapulse/backend_token`.

## Watch Configuration

In the Watch app, open the gear button and set:

- URL: `http://<mac-lan-ip>:8787` only when the backend is started with `QUOTAPULSE_BACKEND_HOST=0.0.0.0`, or your private VPN/tunnel URL
- Token: the token printed by `bash Backend/run_quotapulse_backend.sh pairing`, or the value in `~/.quotapulse/backend_token`

The simulator can usually use `http://127.0.0.1:8787`. A physical Apple Watch must use the Mac's LAN IP.

You can also paste the pairing JSON from the helper into the Watch app's Pairing section:

```sh
bash Backend/run_quotapulse_backend.sh pairing
```

If refresh fails on a physical watch, check the backend from the Mac first:

```sh
curl -sS -H 'Authorization: Bearer <printed-token>' http://127.0.0.1:8787/v1/providers/codex/usage
```

Then use the LAN URL printed by `run_quotapulse_backend.sh` in the Watch app. Do not use `127.0.0.1` on a physical watch; that points to the watch itself.

## LaunchAgent

Install a user LaunchAgent so the backend starts when you log in:

```sh
bash Backend/install_launchd.sh
```

By default the LaunchAgent listens on `127.0.0.1`, which is suitable for the
iOS simulator and local Mac checks only. For a physical iPhone or Apple Watch
on a trusted LAN/private VPN, install it in LAN mode:

```sh
bash Backend/install_launchd.sh --lan
```

Uninstall it:

```sh
bash Backend/uninstall_launchd.sh
```

Logs are written under `~/.quotapulse/logs/`.

## Pairing Payload

Print the current Watch URL and token:

```sh
bash Backend/print_pairing_payload.sh
```

## Debug

Print backend runtime details and Codex app-server request timings:

```sh
QUOTAPULSE_BACKEND_DEBUG=1 QUOTAPULSE_BACKEND_TOKEN=dev-token bash Backend/run_quotapulse_backend.sh
```

The debug output includes the Python path, process ID, host, port, Codex binary path, timeout, history file path, pairing state, and per-request Codex timings. Startup output does not print the token; use the pairing command or token file when configuring the Watch app.

Run a quick local status check without starting a second backend:

```sh
bash Backend/run_quotapulse_backend.sh doctor
```

## Environment

- `QUOTAPULSE_BACKEND_HOST`: default `127.0.0.1`; set `0.0.0.0` only for trusted LAN/private VPN access
- `QUOTAPULSE_BACKEND_PORT`: default `8787`
- `QUOTAPULSE_BACKEND_TOKEN`: optional; when omitted, a random token is generated and saved by the launcher
- `QUOTAPULSE_BACKEND_TOKEN_FILE`: default `~/.quotapulse/backend_token`
- `QUOTAPULSE_ENABLE_PAIRING`: default off; set to `1` to expose `/pairing` to loopback clients only
- `QUOTAPULSE_CODEX_BIN`: default `codex`
- `QUOTAPULSE_CODEX_TIMEOUT`: default `8`
- `QUOTAPULSE_BACKEND_DEBUG`: set to `1` to print debug logs
- `QUOTAPULSE_HISTORY_PATH`: default `~/.quotapulse/codex_history.json`

The script expects `codex app-server --stdio` to work in the same shell.
