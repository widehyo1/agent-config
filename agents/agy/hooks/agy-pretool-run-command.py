#!/usr/bin/env python3 -I
"""Antigravity CLI(agy) PreToolUse(run_command) -> Claude hook 어댑터.

agy 입력(toolCall.args.CommandLine)을 Claude 형식(tool_input.command)으로 변환해
require-run-long-gate.py 와 deny-bash.py 를 실행하고, 결과를 agy JSON(decision/reason)으로 반환한다.
"""
import json
import os
import subprocess
import sys

HOOKS = (
    os.path.expanduser("~/.claude/hooks/require-run-long-gate.py"),
    os.path.expanduser("~/.claude/hooks/deny-bash.py"),
)


def main():
    try:
        payload = json.load(sys.stdin)
    except ValueError:
        print("{}")
        return 0
    args = (payload.get("toolCall") or {}).get("args") or {}
    command = args.get("CommandLine") or args.get("command")
    if not isinstance(command, str) or not command.strip():
        print("{}")
        return 0

    claude_stdin = json.dumps({"tool_input": {"command": command}}, ensure_ascii=False)
    ask_reason = None
    for hook in HOOKS:
        if not os.path.isfile(hook):
            continue
        res = subprocess.run(
            [sys.executable, "-I", hook],
            input=claude_stdin,
            capture_output=True,
            text=True,
            timeout=10,
        )
        if res.returncode == 2:
            reason = (res.stderr or res.stdout or "blocked by hook").strip()
            print(json.dumps({"decision": "deny", "reason": reason}, ensure_ascii=False))
            return 0
        if res.stdout.strip():
            try:
                out = json.loads(res.stdout)
                spec = out.get("hookSpecificOutput") or {}
                if spec.get("permissionDecision") == "ask":
                    ask_reason = spec.get("permissionDecisionReason") or ask_reason
            except ValueError:
                pass

    if ask_reason:
        print(json.dumps({"decision": "ask", "reason": ask_reason}, ensure_ascii=False))
    else:
        print(json.dumps({"decision": "allow"}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
