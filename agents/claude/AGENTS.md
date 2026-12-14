# Claude Code 전용 지침

## 오래 걸리는 작업 규칙

### 실행 전

- 시간은 명령이 아니라 작업 단위(연속·반복 실행의 합)로 추정한다. 3분을 넘으면 예상 시간과 종료 조건을 한 줄로 알린다.
- 반복 실행은 양성 대조군 1건을 통과한 뒤에 시작한다.
- 명령은 스스로 끝나야 한다. 건별·전체 상한과 자식 프로세스 정리를 명령 안에 넣는다.
- 1분을 넘거나 길이를 모르는 명령은 `~/session-tools/run-long --limit <초> (--positive '<대조 1건 명령>' | --single '<이유>') -- <명령>`으로 실행한다. 둘 다 없으면 `run-long`과 전역 PreToolUse hook(`~/.claude/hooks/require-run-long-gate.py`)이 거부한다. GUI·AX 작업에는 `--display`를 더한다.
- 기다리는 명령은 진전의 정의(`--progress`, `--quiet-max`, `--no-progress-check`)를 선언한다.
- 모든 Bash 호출과 `run-long` 실행은 `xr`(`~/.xr`)에 기록된다. 실행 중 목록은 `xj ps`, 로그 끝은 `xj log <exec_id|latest> [줄 수]`, 상세는 `xj show <id>`로 본다(`xj tail`은 사람용).

### 대기 및 종료

- 작업 합계가 10분 안이면 포그라운드 최대 타임아웃으로 실행하고, 넘거나 모르면 하나로 묶어 백그라운드와 로그 파일로 실행한다.
- `run-long` 종료 코드 `75`(정체)는 "모름"이므로 `=== run-long stalled` 증거 묶음을 읽고 원인을 확인한다.
- `run-long` 종료 코드 `76`(차단)은 재시도하지 않고 사용자에게 묻는다(`--retry-reset '<이유>'`는 사용자 승인 시에만 사용). 상태는 `xj breaker <명령>`으로 본다.

## Claude 세션 조사 (`select-claude-session`)

- 메타DB 갱신: `select-claude-session index` (→ `~/claude-session-info.sqlite3`)
- 직접 `sqlite3` 전에 `just -g sess <recipe>` 사용을 우선한다(`agent="claude"`, 기본값).
- `record-feedback add` 기록 시 `--agent claude`를 지정한다.

@~/.claude/AGENTS.shared.md
