# Antigravity CLI (`agy`) 전용 지침

## 규칙 탐색 및 샌드박스

- 전역 규칙은 `~/.gemini/config/AGENTS.md`에서 로드되며, 프로젝트별 `AGENTS.md`/`GEMINI.md`는 CWD에서 저장소 루트(`.git`)까지 탐색한다.
- 기본 샌드박스에서는 워크스페이스 밖 쓰기(`~/claude-session-info.sqlite3`, `~/codex-session-info.sqlite3`, `~/agy-session-info.sqlite3`, `/Applications` 등)가 차단되므로, 색인 갱신(`just -g sess ...`, `select-agy-session index`) 등 외부 쓰기가 필요한 명령은 샌드박스 밖 실행(`BypassSandbox: true`)으로 처리하고 읽기 전용 조회는 `SESS_NO_INDEX=1`을 활용한다.

## `agy` 훅 연계 (`hooks.json`)

- `~/.gemini/config/hooks.json`에서 `PreToolUse(run_command)`는 `agy-pretool-run-command.py` 어댑터를 통해 `require-run-long-gate.py`와 `deny-bash.py`를 실행하고, `SessionStart`는 `agy-session-start.py`를 통해 `record-feedback hook session-start` 요약을 주입한다.

## `agy` 세션 조사 (`select-agy-session` · `just -g sess`)

- 메타DB 갱신: `select-agy-session index` (→ `~/agy-session-info.sqlite3`, 작업용 alias도 `select-agy-session`, 샌드박스 밖 실행).
- 조회: 색인 후 세션 대화·명령·출력 검색은 `transcript.jsonl` 직접 `rg`/반복 읽기보다 `SESS_NO_INDEX=1 just -g sess <find|msgs|execs|call|sql> ... agy`를 우선 사용한다(`agent` 기본값이 `claude`이므로 `agy`를 명시하고, `current` 대신 `latest`·세션 ID 앞부분·`session_key`를 넘긴다).
- 재생: `select-agy-session replay --include-exec <경로>`는 사람을 위한 TUI다. 에이전트는 실행하지 않는다. 서브세션 표시 여부는 selector 옵션(`--include-subsessions`)으로 제어한다.
