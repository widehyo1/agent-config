#!/usr/bin/env python3 -I
"""Antigravity CLI(agy) SessionStart hook 어댑터.

record-feedback hook session-start 출력을 agy protojson(injectSteps.systemMessage) 형식으로 감싼다.
"""
import json
import os
import subprocess
import sys


def extract_text(raw):
    text = raw.strip()
    if not text:
        return ""
    try:
        data = json.loads(text)
    except ValueError:
        return text
    if isinstance(data, dict):
        spec = data.get("hookSpecificOutput") or {}
        return (spec.get("additionalContext") or data.get("systemMessage") or "").strip()
    return text


def main():
    _ = sys.stdin.read()
    script = os.path.expanduser("~/session-tools/record-feedback")
    if not os.path.isfile(script):
        print("{}")
        return 0
    res = subprocess.run(
        [script, "hook", "session-start"],
        capture_output=True,
        text=True,
        timeout=10,
    )
    msg = extract_text(res.stdout)
    if not msg:
        print("{}")
        return 0
    print(json.dumps({
        "injectSteps": [
            {"systemMessage": {"systemMessage": msg}}
        ]
    }, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
