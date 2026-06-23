#!/usr/bin/env python3
"""Local QuotaPulse backend for reading Codex CLI account limits.

Run on the Mac that is signed in to Codex:

    python3 Backend/quotapulse_codex_backend.py

The watch app reads http://<mac-ip>:8787/v1/providers/codex/usage with a bearer
token. The helper talks to `codex app-server --stdio` and translates the
experimental app-server payload into QuotaPulse's stable JSON shape.
"""

from __future__ import annotations

import json
import errno
import os
import secrets
import select
import shutil
import signal
import socket
import subprocess
import sys
import threading
import time
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any
from urllib.parse import urlparse


HOST = os.environ.get("QUOTAPULSE_BACKEND_HOST", "127.0.0.1")
PORT = int(os.environ.get("QUOTAPULSE_BACKEND_PORT", "8787"))
TOKEN = os.environ.get("QUOTAPULSE_BACKEND_TOKEN") or secrets.token_urlsafe(24)
CODEX_BIN = os.environ.get("QUOTAPULSE_CODEX_BIN", "codex")
REQUEST_TIMEOUT_SECONDS = float(os.environ.get("QUOTAPULSE_CODEX_TIMEOUT", "8"))
DEBUG = os.environ.get("QUOTAPULSE_BACKEND_DEBUG", "").lower() in {"1", "true", "yes", "on"}
ENABLE_PAIRING = os.environ.get("QUOTAPULSE_ENABLE_PAIRING", "").lower() in {"1", "true", "yes", "on"}
BACKEND_VERSION = "0.2"
HISTORY_PATH = Path(
    os.environ.get(
        "QUOTAPULSE_HISTORY_PATH",
        str(Path.home() / ".quotapulse" / "codex_history.json"),
    )
)


def debug_log(message: str) -> None:
    if DEBUG:
        print(f"[debug] {message}", file=sys.stderr, flush=True)


def detect_lan_ip() -> str | None:
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
            sock.connect(("8.8.8.8", 80))
            ip = sock.getsockname()[0]
            if ip and not ip.startswith("127."):
                return ip
    except OSError:
        pass
    return None


def is_loopback_host(host: str) -> bool:
    return host in {"localhost", "::1"} or host.startswith("127.")


def watch_base_url() -> str:
    if is_loopback_host(HOST):
        host = "127.0.0.1"
    elif HOST in {"0.0.0.0", "::"}:
        host = detect_lan_ip() or "127.0.0.1"
    else:
        host = HOST
    return f"http://{host}:{PORT}"


def health_payload() -> dict[str, Any]:
    return {
        "ok": True,
        "service": "quotapulse-codex-backend",
        "version": BACKEND_VERSION,
    }


def diagnostics_payload() -> dict[str, Any]:
    codex_path = shutil.which(CODEX_BIN)
    return {
        "ok": True,
        "service": "quotapulse-codex-backend",
        "version": BACKEND_VERSION,
        "host": HOST,
        "port": PORT,
        "watchURL": watch_base_url(),
        "codexCommand": CODEX_BIN,
        "codexPath": codex_path,
        "codexAvailable": codex_path is not None,
        "tokenConfigured": bool(TOKEN),
        "historyPath": str(HISTORY_PATH),
        "debug": DEBUG,
        "pairingEnabled": ENABLE_PAIRING,
    }


class CodexAppServerError(RuntimeError):
    pass


class CodexAppServerClient:
    def __init__(self) -> None:
        self._process: subprocess.Popen[str] | None = None
        self._next_id = 1
        self._lock = threading.Lock()

    def close(self) -> None:
        with self._lock:
            if self._process and self._process.poll() is None:
                self._process.terminate()
            self._process = None

    def read_usage_snapshot(self) -> dict[str, Any]:
        with self._lock:
            self._ensure_started()
            try:
                account = self._request("account/read", {"refreshToken": False})
                limits = self._request("account/rateLimits/read", None)
                usage = self._request("account/usage/read", None)
            except Exception:
                self._restart()
                account = self._request("account/read", {"refreshToken": False})
                limits = self._request("account/rateLimits/read", None)
                usage = self._request("account/usage/read", None)

        return build_quota_response(account, limits, usage)

    def _ensure_started(self) -> None:
        if self._process and self._process.poll() is None:
            return

        debug_log(f"starting Codex app-server: {CODEX_BIN} app-server --stdio")
        self._process = subprocess.Popen(
            [CODEX_BIN, "app-server", "--stdio"],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            bufsize=1,
        )
        debug_log(f"Codex app-server pid: {self._process.pid}")
        self._initialize()

    def _restart(self) -> None:
        if self._process and self._process.poll() is None:
            self._process.terminate()
        self._process = None
        self._ensure_started()

    def _initialize(self) -> None:
        self._request(
            "initialize",
            {
                "clientInfo": {
                    "name": "QuotaPulse",
                    "version": "0.1.0",
                },
                "capabilities": {
                    "experimentalApi": True,
                },
            },
        )

    def _request(self, method: str, params: Any) -> dict[str, Any]:
        if not self._process or not self._process.stdin or not self._process.stdout:
            raise CodexAppServerError("Codex app-server is not running")

        started_at = time.monotonic()
        request_id = self._next_id
        self._next_id += 1
        debug_log(f"Codex request #{request_id}: {method}")
        message = {
            "jsonrpc": "2.0",
            "id": request_id,
            "method": method,
            "params": params,
        }
        self._process.stdin.write(json.dumps(message, separators=(",", ":")) + "\n")
        self._process.stdin.flush()

        deadline = time.monotonic() + REQUEST_TIMEOUT_SECONDS
        while time.monotonic() < deadline:
            timeout = max(0, deadline - time.monotonic())
            ready, _, _ = select.select([self._process.stdout], [], [], timeout)
            if not ready:
                break

            line = self._process.stdout.readline()
            if not line:
                raise CodexAppServerError("Codex app-server closed stdout")

            try:
                payload = json.loads(line)
            except json.JSONDecodeError:
                continue

            if payload.get("id") != request_id:
                continue

            if "error" in payload:
                debug_log(f"Codex request #{request_id} failed after {time.monotonic() - started_at:.2f}s")
                raise CodexAppServerError(str(payload["error"]))
            result = payload.get("result")
            if isinstance(result, dict):
                debug_log(f"Codex request #{request_id} ok after {time.monotonic() - started_at:.2f}s")
                return result
            if result is None:
                debug_log(f"Codex request #{request_id} ok after {time.monotonic() - started_at:.2f}s")
                return {}
            raise CodexAppServerError(f"Unexpected response for {method}: {result!r}")

        debug_log(f"Codex request #{request_id} timed out after {REQUEST_TIMEOUT_SECONDS:.2f}s")
        raise CodexAppServerError(f"Timed out waiting for {method}")


def build_quota_response(
    account_response: dict[str, Any],
    limits_response: dict[str, Any],
    usage_response: dict[str, Any],
) -> dict[str, Any]:
    now = datetime.now(timezone.utc)
    account = account_response.get("account") or {}
    rate_limits = limits_response.get("rateLimits") or {}
    limits_by_id = limits_response.get("rateLimitsByLimitId") or {}

    buckets = build_limit_buckets(rate_limits, limits_by_id)
    primary_remaining = first_remaining_percent(buckets)
    trend = update_remaining_history(primary_remaining, now)
    plan_type = account.get("planType") or rate_limits.get("planType") or "unknown"
    account_label = account.get("email") or account.get("type") or "Codex"
    model_name = "Codex CLI"

    return {
        "provider": "codex",
        "remainingPercent": primary_remaining,
        "usedToday": None,
        "limitLabel": f"{format_plan_name(plan_type)} plan",
        "resetAt": first_reset_iso(buckets),
        "lastUpdatedAt": now.isoformat(),
        "accountSummary": {
            "accountLabel": account_label,
            "planName": format_plan_name(plan_type),
            "modelName": model_name,
            "warningMessage": stale_warning(rate_limits, limits_by_id),
            "isStale": False,
        },
        "limits": buckets,
        "trend": trend,
        "usageSummary": build_usage_summary(usage_response),
        "usageBars": build_usage_bars(usage_response),
        "isAvailable": True,
    }


def build_usage_summary(usage_response: dict[str, Any]) -> dict[str, Any] | None:
    summary = usage_response.get("summary")
    if not isinstance(summary, dict):
        return None

    payload: dict[str, Any] = {}
    for source_key, target_key in (
        ("lifetimeTokens", "lifetimeTokens"),
        ("peakDailyTokens", "peakDailyTokens"),
        ("currentStreakDays", "currentStreakDays"),
        ("longestStreakDays", "longestStreakDays"),
    ):
        value = summary.get(source_key)
        if isinstance(value, (int, float)):
            payload[target_key] = int(value)
    return payload or None


def build_usage_bars(usage_response: dict[str, Any]) -> list[dict[str, Any]]:
    buckets = usage_response.get("dailyUsageBuckets")
    if not isinstance(buckets, list):
        return []

    bars: list[dict[str, Any]] = []
    for bucket in buckets:
        if not isinstance(bucket, dict):
            continue
        date = bucket.get("startDate")
        total_tokens = token_value(bucket.get("tokens"))
        if not isinstance(date, str) or total_tokens is None:
            continue

        segments = usage_segments(bucket, total_tokens)
        bars.append(
            {
                "date": date,
                "totalTokens": total_tokens,
                "segments": segments,
            }
        )

    return bars[-30:]


def usage_segments(bucket: dict[str, Any], total_tokens: int) -> list[dict[str, Any]]:
    for key in ("segments", "breakdown", "categories", "usageByCategory"):
        raw_segments = bucket.get(key)
        segments = parse_usage_segments(raw_segments)
        if segments:
            return segments

    return [
        {
            "kind": "total",
            "label": "Total",
            "tokens": total_tokens,
        }
    ]


def parse_usage_segments(raw_segments: Any) -> list[dict[str, Any]]:
    segments: list[dict[str, Any]] = []
    if isinstance(raw_segments, dict):
        iterable = raw_segments.items()
        for key, value in iterable:
            tokens = token_value(value)
            if tokens is None:
                continue
            kind, label = usage_segment_identity(str(key))
            segments.append({"kind": kind, "label": label, "tokens": tokens})
    elif isinstance(raw_segments, list):
        for item in raw_segments:
            if not isinstance(item, dict):
                continue
            raw_kind = item.get("kind") or item.get("category") or item.get("label") or item.get("source") or "total"
            tokens = token_value(item.get("tokens") or item.get("value"))
            if tokens is None:
                continue
            kind, label = usage_segment_identity(str(raw_kind))
            segments.append({"kind": kind, "label": label, "tokens": tokens})

    return segments


def usage_segment_identity(raw_key: str) -> tuple[str, str]:
    normalized = raw_key.strip().lower().replace("-", "_").replace(" ", "_")
    if normalized in {"cli", "codex_cli", "terminal"}:
        return "cli", "CLI"
    if normalized in {"uncategorized", "unknown", "other"}:
        return "uncategorized", "Uncategorized"
    if normalized in {"total", "all"}:
        return "total", "Total"
    return normalized or "total", raw_key.strip() or "Total"


def token_value(value: Any) -> int | None:
    if isinstance(value, bool):
        return None
    if isinstance(value, (int, float)):
        return max(0, int(value))
    if isinstance(value, dict):
        for key in ("tokens", "value", "totalTokens"):
            parsed = token_value(value.get(key))
            if parsed is not None:
                return parsed
    return None


def build_limit_buckets(
    default_snapshot: dict[str, Any],
    snapshots_by_id: dict[str, Any],
) -> list[dict[str, Any]]:
    buckets: list[dict[str, Any]] = []

    codex_snapshot = snapshots_by_id.get("codex") or default_snapshot
    append_window_bucket(
        buckets,
        snapshot=codex_snapshot,
        window_key="primary",
        kind="codexFiveHour",
        group="codex",
        title="5h limit",
        fallback_duration_mins=300,
    )
    append_window_bucket(
        buckets,
        snapshot=codex_snapshot,
        window_key="secondary",
        kind="codexWeekly",
        group="codex",
        title="Weekly limit",
        fallback_duration_mins=10_080,
    )

    for limit_id, snapshot in snapshots_by_id.items():
        if limit_id == "codex" or not isinstance(snapshot, dict):
            continue

        display_name = display_name_for_limit(limit_id, snapshot)
        append_window_bucket(
            buckets,
            snapshot=snapshot,
            window_key="primary",
            kind="sparkFiveHour",
            group="modelSpecific",
            title=f"{display_name} 5h",
            fallback_duration_mins=300,
        )
        append_window_bucket(
            buckets,
            snapshot=snapshot,
            window_key="secondary",
            kind="sparkWeekly",
            group="modelSpecific",
            title=f"{display_name} Weekly",
            fallback_duration_mins=10_080,
        )

    if not buckets:
        spend_control = default_snapshot.get("individualLimit")
        if isinstance(spend_control, dict):
            buckets.append(spend_control_bucket(spend_control))

    return buckets


def append_window_bucket(
    buckets: list[dict[str, Any]],
    *,
    snapshot: dict[str, Any],
    window_key: str,
    kind: str,
    group: str,
    title: str,
    fallback_duration_mins: int,
) -> None:
    window = snapshot.get(window_key)
    if not isinstance(window, dict):
        return

    used_percent = window.get("usedPercent")
    remaining_percent = None
    if isinstance(used_percent, (int, float)):
        remaining_percent = max(0, min(1, (100 - float(used_percent)) / 100))

    buckets.append(
        {
            "kind": kind,
            "group": group,
            "title": title,
            "remainingPercent": remaining_percent,
            "detail": reset_detail(window, fallback_duration_mins),
            "resetAt": timestamp_to_iso(window.get("resetsAt")),
        }
    )


def spend_control_bucket(spend_control: dict[str, Any]) -> dict[str, Any]:
    remaining = spend_control.get("remainingPercent")
    remaining_percent = None
    if isinstance(remaining, (int, float)):
        remaining_percent = max(0, min(1, float(remaining) / 100))
    used = spend_control.get("used") or "unknown used"
    limit = spend_control.get("limit") or "unknown limit"
    return {
        "kind": "codexWeekly",
        "group": "codex",
        "title": "Usage limit",
        "remainingPercent": remaining_percent,
        "detail": f"{used} used / {limit}",
        "resetAt": timestamp_to_iso(spend_control.get("resetsAt")),
    }


def reset_detail(window: dict[str, Any], fallback_duration_mins: int) -> str:
    resets_at = window.get("resetsAt")
    if isinstance(resets_at, (int, float)):
        reset_date = datetime.fromtimestamp(float(resets_at), timezone.utc).astimezone()
        now = datetime.now().astimezone()
        if reset_date.date() == now.date():
            return f"resets {reset_date:%H:%M}"
        return f"resets {reset_date:%H:%M on %d %b}"

    duration = window.get("windowDurationMins") or fallback_duration_mins
    if duration >= 10_080:
        return "weekly window"
    if duration >= 60:
        return f"{int(duration / 60)}h window"
    return f"{duration}m window"


def update_remaining_history(
    remaining_percent: float | None,
    now: datetime,
) -> list[dict[str, Any]]:
    history = load_history()
    if remaining_percent is None:
        return history_trend(history)

    day_key = now.date().isoformat()
    previous = history.get(day_key)
    if isinstance(previous, (int, float)):
        history[day_key] = min(float(previous), remaining_percent)
    else:
        history[day_key] = remaining_percent

    trimmed_items = sorted(history.items())[-30:]
    history = {key: value for key, value in trimmed_items}
    save_history(history)
    return history_trend(history)


def load_history() -> dict[str, float]:
    try:
        raw = json.loads(HISTORY_PATH.read_text(encoding="utf-8"))
    except (FileNotFoundError, json.JSONDecodeError, OSError):
        return {}

    if not isinstance(raw, dict):
        return {}

    history: dict[str, float] = {}
    for key, value in raw.items():
        if isinstance(key, str) and isinstance(value, (int, float)):
            history[key] = max(0, min(1, float(value)))
    return history


def save_history(history: dict[str, float]) -> None:
    try:
        HISTORY_PATH.parent.mkdir(parents=True, exist_ok=True)
        HISTORY_PATH.write_text(json.dumps(history, indent=2, sort_keys=True), encoding="utf-8")
    except OSError:
        pass


def history_trend(history: dict[str, float]) -> list[dict[str, Any]]:
    if not history:
        return []

    trend = []
    for day, remaining in sorted(history.items())[-7:]:
        trend.append(
            {
                "date": day,
                "remainingPercent": remaining,
            }
        )
    return trend


def first_remaining_percent(buckets: list[dict[str, Any]]) -> float | None:
    for bucket in buckets:
        value = bucket.get("remainingPercent")
        if isinstance(value, (int, float)):
            return float(value)
    return None


def first_reset_iso(buckets: list[dict[str, Any]]) -> str | None:
    for bucket in buckets:
        reset_at = bucket.get("resetAt")
        if isinstance(reset_at, str):
            return reset_at
    return None


def stale_warning(
    default_snapshot: dict[str, Any],
    snapshots_by_id: dict[str, Any],
) -> str | None:
    snapshots = [default_snapshot, *snapshots_by_id.values()]
    for snapshot in snapshots:
        if isinstance(snapshot, dict) and snapshot.get("rateLimitReachedType"):
            return str(snapshot["rateLimitReachedType"]).replace("_", " ")
    return None


def display_name_for_limit(limit_id: str, snapshot: dict[str, Any]) -> str:
    limit_name = snapshot.get("limitName")
    raw = str(limit_name or limit_id)
    if "spark" in raw.lower():
        return "Spark"
    return raw.replace("_", " ").replace("-", " ").title()


def format_plan_name(plan_type: Any) -> str:
    raw = str(plan_type or "unknown")
    names = {
        "free": "Free",
        "go": "Go",
        "plus": "Plus",
        "pro": "Pro",
        "prolite": "Pro Lite",
        "team": "Team",
        "business": "Business",
        "enterprise": "Enterprise",
        "edu": "Edu",
        "self_serve_business_usage_based": "Business",
        "enterprise_cbp_usage_based": "Enterprise",
        "unknown": "Unknown",
    }
    return names.get(raw, raw.replace("_", " ").title())


def timestamp_to_iso(value: Any) -> str | None:
    if not isinstance(value, (int, float)):
        return None
    return datetime.fromtimestamp(float(value), timezone.utc).isoformat()


class QuotaPulseHandler(BaseHTTPRequestHandler):
    server_version = f"QuotaPulseCodexBackend/{BACKEND_VERSION}"

    def do_GET(self) -> None:
        path = urlparse(self.path).path
        if path == "/health":
            self._write_json(200, health_payload())
            return

        if path == "/v1/diagnostics":
            if not self._authorized():
                self._write_json(401, {"error": "unauthorized"})
                return
            self._write_json(200, diagnostics_payload())
            return

        if path == "/pairing":
            if not ENABLE_PAIRING:
                self._write_json(404, {"error": "not_found"})
                return
            if not self._is_loopback_client():
                self._write_json(403, {"error": "pairing_forbidden"})
                return
            self._write_json(
                200,
                {
                    "url": watch_base_url(),
                    "token": TOKEN,
                    "version": BACKEND_VERSION,
                },
            )
            return

        if path != "/v1/providers/codex/usage":
            self._write_json(404, {"error": "not_found"})
            return

        if not self._authorized():
            self._write_json(401, {"error": "unauthorized"})
            return

        try:
            payload = self.server.codex_client.read_usage_snapshot()  # type: ignore[attr-defined]
        except Exception as exc:
            debug_log(f"usage request failed: {exc}")
            self._write_json(
                502,
                {
                    "error": "codex_unavailable",
                    "message": "Codex backend is unavailable.",
                },
            )
            return

        self._write_json(200, payload)

    def log_message(self, format: str, *args: Any) -> None:
        sys.stderr.write("%s - %s\n" % (self.address_string(), format % args))

    def _authorized(self) -> bool:
        expected = f"Bearer {TOKEN}"
        provided = self.headers.get("Authorization") or ""
        return secrets.compare_digest(provided, expected)

    def _is_loopback_client(self) -> bool:
        host = self.client_address[0]
        return host == "::1" or host.startswith("127.")

    def _write_json(self, status: int, payload: dict[str, Any]) -> None:
        body = json.dumps(payload, separators=(",", ":")).encode("utf-8")
        try:
            self.send_response(status)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(body)
        except (BrokenPipeError, ConnectionResetError):
            self.log_message("client disconnected before response body was sent")


class QuotaPulseServer(ThreadingHTTPServer):
    codex_client: CodexAppServerClient
    daemon_threads = True


def main() -> int:
    if DEBUG:
        print("QuotaPulse backend debug:", file=sys.stderr, flush=True)
        print(f"  pid: {os.getpid()}", file=sys.stderr, flush=True)
        print(f"  python: {sys.executable}", file=sys.stderr, flush=True)
        print(f"  host: {HOST}", file=sys.stderr, flush=True)
        print(f"  port: {PORT}", file=sys.stderr, flush=True)
        print(f"  codex command: {CODEX_BIN}", file=sys.stderr, flush=True)
        print(f"  codex path: {shutil.which(CODEX_BIN) or '<not found>'}", file=sys.stderr, flush=True)
        print(f"  codex timeout: {REQUEST_TIMEOUT_SECONDS}s", file=sys.stderr, flush=True)
        print(f"  history path: {HISTORY_PATH}", file=sys.stderr, flush=True)
        print(f"  token configured: {'yes' if TOKEN else 'no'}", file=sys.stderr, flush=True)
        print(f"  pairing enabled: {'yes' if ENABLE_PAIRING else 'no'}", file=sys.stderr, flush=True)

    try:
        server = QuotaPulseServer((HOST, PORT), QuotaPulseHandler)
    except OSError as exc:
        if exc.errno == errno.EADDRINUSE:
            print(
                f"QuotaPulse backend port {PORT} is already in use. "
                f"Stop the existing backend or set QUOTAPULSE_BACKEND_PORT.",
                file=sys.stderr,
            )
            return 48
        raise

    server.codex_client = CodexAppServerClient()

    def shutdown(signum: int, _frame: Any) -> None:
        server.codex_client.close()
        threading.Thread(target=server.shutdown, daemon=True).start()

    signal.signal(signal.SIGTERM, shutdown)
    signal.signal(signal.SIGINT, shutdown)

    print("QuotaPulse backend token: configured", flush=True)
    print(f"QuotaPulse Codex backend listening on http://{HOST}:{PORT}", flush=True)
    try:
        server.serve_forever()
    finally:
        server.codex_client.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
