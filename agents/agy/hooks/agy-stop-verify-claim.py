#!/usr/bin/env python3 -I
"""Antigravity CLI(agy) Stop hook(경고 전용): 이번 턴에서 확인·반영·완료 주장을 했는데
run_command를 한 번도 실행하지 않았으면 systemMessage 경고를 주입한다.
"""
import json
import re
import sys

CLAIM_RE = re.compile(
    r"반영(했|됨|됐)|완료(했|됨|됐)|확인(했|됨|됐)|통과(했|함|했다)|적용(했|됨|됐)|배포(했|됨|됐)|"
    r"고쳤|수정했|검증(했|됨|됐)|정상(입니다|이다|으로)|설치(했|됨|됐)|"
    r"\b(done|fixed|verified|deployed|passed|applied)\b",
    re.IGNORECASE,
)


def load_entries(path):
    entries = []
    with open(path, encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if line:
                try:
                    entries.append(json.loads(line))
                except json.JSONDecodeError:
                    continue
    return entries


def is_user_step(entry):
    t = str(entry.get("type") or "").upper()
    return t in ("USER_INPUT", "USER")


def has_run_command(entries):
    for entry in entries:
        t = str(entry.get("type") or "").upper()
        if "RUN_COMMAND" in t:
            return True
        for tc in entry.get("tool_calls") or []:
            if isinstance(tc, dict) and str(tc.get("name") or "").lower() == "run_command":
                return True
    return False


def last_planner_text(entries):
    for entry in reversed(entries):
        if str(entry.get("type") or "").upper() == "PLANNER_RESPONSE":
            content = entry.get("content")
            if isinstance(content, str) and content.strip():
                return content
            if isinstance(entry.get("text"), str):
                return entry["text"]
    return ""


def main():
    try:
        data = json.load(sys.stdin)
        path = data.get("transcriptPath")
        if not path:
            print("{}")
            return 0
        entries = load_entries(path)
        last_user = -1
        for i, e in enumerate(entries):
            if is_user_step(e):
                last_user = i
        turn = entries[last_user + 1:]
        text = last_planner_text(turn)
        m = CLAIM_RE.search(text)
        if not m or has_run_command(turn):
            print("{}")
            return 0
        warning = (f"[경고] 이번 턴에서 '{m.group(0)}'라고 말했지만 run_command로 확인한 기록이 없다. "
                   "대상의 실제 상태를 명령 출력으로 확인한 뒤 보고한다.")
        print(json.dumps({"injectSteps": [{"systemMessage": {"systemMessage": warning}}]}, ensure_ascii=False))
    except Exception:
        print("{}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
