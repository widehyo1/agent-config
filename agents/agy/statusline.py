#!/usr/bin/env python3
"""Custom Antigravity CLI status line displaying /usage quota summary."""

from datetime import datetime, timezone
import getpass
import json
import os
import re
import subprocess
import sys
import tempfile
import time

REQUIRED_BUCKETS = ("gemini-weekly", "gemini-5h", "3p-weekly", "3p-5h")
_SAFE_USER = re.sub(r"[^A-Za-z0-9._-]", "_", getpass.getuser() or "user")
_TMP_DIR = tempfile.gettempdir()
CACHE_PATH = os.path.join(_TMP_DIR, f"agy_usage_cache_{_SAFE_USER}.json")
LOCK_PATH = os.path.join(_TMP_DIR, f"agy_usage_cache_{_SAFE_USER}.lock")
CACHE_TTL_SECONDS = 60
LOCK_TTL_SECONDS = 15

RESET = "\033[0m"
BOLD = "\033[1m"
DIM = "\033[2m"
GRAY = "\033[90m"
CYAN = "\033[36m"
GREEN = "\033[32m"
YELLOW = "\033[33m"
RED = "\033[31m"


def _parse_usage_json(raw_text: str) -> dict:
    """Extract bucket map from `agy usage --json` stdout."""
    payload = json.loads(raw_text)
    groups = payload.get("command", {}).get("data", {}).get("groups", [])
    buckets = {}
    for group in groups:
        for b in group.get("buckets", []):
            bid = b.get("id")
            if bid:
                buckets[bid] = {
                    "remaining_fraction": b.get("remaining_fraction"),
                    "reset_time": b.get("reset_time"),
                }
    return buckets


def _spawn_background_refresh() -> None:
    """Refresh usage cache asynchronously without blocking the status line."""
    try:
        with open(LOCK_PATH, "w", encoding="utf-8") as f:
            f.write(str(time.time()))
        helper = (
            "import os, subprocess, sys; "
            "p = subprocess.run(['agy', 'usage', '--json'], capture_output=True, text=True, timeout=10); "
            "tmp = sys.argv[1] + '.tmp'; "
            "open(tmp, 'w').write(p.stdout) if p.returncode == 0 and p.stdout.strip() else None; "
            "os.replace(tmp, sys.argv[1]) if os.path.exists(tmp) else None"
        )
        popen_kwargs = (
            {"creationflags": subprocess.CREATE_NEW_PROCESS_GROUP}
            if sys.platform == "win32"
            else {"start_new_session": True}
        )
        subprocess.Popen(
            [sys.executable, "-c", helper, CACHE_PATH],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            **popen_kwargs,
        )
    except Exception:
        pass


def _load_cached_usage() -> dict:
    """Load cached `agy usage --json` buckets, refreshing if stale."""
    now = time.time()
    cache_exists = os.path.exists(CACHE_PATH)
    cache_stale = True
    buckets = {}

    if cache_exists:
        try:
            mtime = os.path.getmtime(CACHE_PATH)
            cache_stale = (now - mtime) >= CACHE_TTL_SECONDS
            with open(CACHE_PATH, "r", encoding="utf-8") as f:
                buckets = _parse_usage_json(f.read())
        except Exception:
            cache_stale = True

    if not cache_exists or cache_stale:
        lock_recent = False
        if os.path.exists(LOCK_PATH):
            try:
                lock_recent = (now - os.path.getmtime(LOCK_PATH)) < LOCK_TTL_SECONDS
            except Exception:
                pass
        if not lock_recent:
            _spawn_background_refresh()

    return buckets


def _format_duration(seconds: float) -> str:
    secs = max(0, int(seconds))
    days, rem = divmod(secs, 86400)
    hours, rem = divmod(rem, 3600)
    minutes, _ = divmod(rem, 60)
    if days > 0:
        return f"{days}d{hours}h{minutes}m"
    if hours > 0:
        return f"{hours}h{minutes}m"
    return f"{minutes}m"


def _format_reset(bucket: dict, frac: float) -> str:
    secs = bucket.get("reset_in_seconds")
    if secs is None and bucket.get("reset_time"):
        try:
            rt = datetime.fromisoformat(bucket["reset_time"].replace("Z", "+00:00"))
            secs = (rt - datetime.now(timezone.utc)).total_seconds()
        except Exception:
            secs = None
    if secs is not None and secs > 0:
        return _format_duration(secs)
    if frac >= 0.9999:
        return "avail"
    return "--"


def _format_bucket(label: str, bucket: dict | None, bar_len: int) -> str:
    if not bucket or bucket.get("remaining_fraction") is None:
        bar = f"{GRAY}{'░' * bar_len}{RESET}"
        return f"{DIM}{label}{RESET} [{bar}] {DIM}   --  (--){RESET}"

    frac = max(0.0, min(1.0, float(bucket["remaining_fraction"])))
    pct = frac * 100.0
    if pct >= 50.0:
        color = GREEN
    elif pct >= 20.0:
        color = YELLOW
    else:
        color = RED

    filled = round(frac * bar_len)
    bar = f"{color}{'█' * filled}{GRAY}{'░' * (bar_len - filled)}{RESET}"
    reset_str = _format_reset(bucket, frac)
    return f"{DIM}{label}{RESET} [{bar}] {color}{pct:6.2f}%{RESET} {GRAY}({reset_str}){RESET}"


def main() -> None:
    try:
        raw = sys.stdin.read()
        data = json.loads(raw) if raw.strip() else {}
    except Exception:
        data = {}

    email = data.get("email") or ""
    term_width = int(data.get("terminal_width") or 100)
    quota = dict(data.get("quota") or {})

    if any(k not in quota for k in REQUIRED_BUCKETS):
        cached = _load_cached_usage()
        for k, v in cached.items():
            if k not in quota:
                quota[k] = v

    if term_width >= 105:
        bar_len = 16
        sep = f"  {GRAY}│{RESET}  "
        g_name = f"{CYAN}{BOLD}Gemini    {RESET}"
        c_name = f"{CYAN}{BOLD}Claude/GPT{RESET}"
    elif term_width >= 85:
        bar_len = 10
        sep = f" {GRAY}│{RESET} "
        g_name = f"{CYAN}{BOLD}Gemini{RESET} "
        c_name = f"{CYAN}{BOLD}Claude{RESET} "
    else:
        bar_len = 6
        sep = f"{GRAY}│{RESET}"
        g_name = f"{CYAN}{BOLD}Gem{RESET} "
        c_name = f"{CYAN}{BOLD}3P {RESET} "

    header = f"{BOLD}Quota{RESET}"
    if email:
        header += f" {GRAY}· {email}{RESET}"

    g_5h = _format_bucket("5h", quota.get("gemini-5h"), bar_len)
    g_wk = _format_bucket("W ", quota.get("gemini-weekly"), bar_len)
    c_5h = _format_bucket("5h", quota.get("3p-5h"), bar_len)
    c_wk = _format_bucket("W ", quota.get("3p-weekly"), bar_len)

    print(header)
    print(f"  {g_name} {g_5h}{sep}{g_wk}")
    print(f"  {c_name} {c_5h}{sep}{c_wk}")


if __name__ == "__main__":
    main()
