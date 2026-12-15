# 전역 에이전트 지침

주제별 상세 내용과 위치는 연결된 문서를 참조한다.

## 1. 개발 도구 · 유틸리티

- **Python**: 전역에 설치하지 말고 `./uv_toolbox/`를 이용한다.
- **Node**: `nvm` 기반으로 사용한다.
- **Rust**: `cargo`로 설치하고, 가능한 경우 `rustup`으로 최신화한다.
- **목록 비교**: 두 목록을 식별자로 비교할 때는 [diff.awk](__HOME__/.cli/awk/diff.awk)를 변형하여 사용한다.
- **개인 CLI 도구 목록**: [개인 CLI 도구·유틸리티 목록](__AGENT_CONFIG_HOME__/shared/personal-tools.md) — `duckdb`, `rg`, `fd`, `xlsx2csv`, `csvkit` 및 `~/.cli`, `~/.cargo/bin` 제작 도구 안내.

## 2. 로컬 에이전트 도구 · 실험 저장소

- **소스맵**: [로컬 에이전트 도구·실험 저장소 소스맵](__AGENT_CONFIG_HOME__/shared/local-tools-source-map.md) — `xr`(`__HOME__/gitclone/xr`), `lab`(`__HOME__/lab`), `agent-guards`(`__HOME__/gitclone/agent-guards`)의 구조와 진입점.

- **설정 저장소**: `__HOME__/gitclone/agent-config` — 전역 지침, 설치 스크립트, `just` 레시피 및 `session-tools` 원본.
- **사용자 도구**: `__HOME__/.cli` (실행 파일 `__HOME__/.cli/bin`), Rust 도구 `__HOME__/.cargo/bin`; 상세 목록은 위 개인 CLI 도구 목록 참조.

## 3. 세션 조사 및 `session-tools/` 작성

- **조사·작성 가이드**: [세션 도구 조사 및 작성 가이드](__HOME__/session-tools-guide.md) — 후보 검증, SQLite 조회 쿼리, `session-tools/` 스크립트 작성 규칙.
- **조사 도구와 메타DB**:
  - Codex: `select-codex-session index` → `~/codex-session-info.sqlite3`
  - Claude Code: `select-claude-session index` → `~/claude-session-info.sqlite3`
  - Antigravity CLI(`agy`): `select-agy-session index` → `~/agy-session-info.sqlite3`
- **규칙**: 세션을 조회하기 전에 반드시 해당 `index` 하위 명령으로 메타DB를 갱신한다. 인자 없는 선택기와 `replay`는 대화형 TUI이므로 에이전트가 실행하지 않는다.
- **세션 조회 우선순위**: 세션 대화·명령·출력 검색은 원문 JSONL(`transcript.jsonl`, `~/.claude/projects/*.jsonl`, `~/.codex/sessions/*.jsonl`)을 직접 스캔하기 전에 `just -g sess <find|msgs|execs|call|sql|schema> ... <claude|codex|agy>`를 사용한다(색인 갱신 직후 읽기 전용 조회는 `SESS_NO_INDEX=1`). 비-셸 도구 호출처럼 메타DB에 없는 세부만 원문에서 필요한 범위로 확인하며 가드가 차단하면 사유를 명시한 `# guard-ok:sessraw <이유>`를 사용한다. `replay`는 사람이 사용하는 TUI다. 반복 사용과 재사용 가치가 확인된 명령은 해당 작업 디렉터리의 `session-tools/`에 기록한다.
- **agy 조회**: `agent` 기본값은 `claude`이므로 `agy`를 명시한다. 세션 인자는 `current` 대신 `latest`, 세션 ID 앞부분 또는 `session_key`를 사용한다. 예: `SESS_NO_INDEX=1 just -g sess find "" agy 20 .`, `SESS_NO_INDEX=1 just -g sess msgs latest agy`.

## 4. 지적 장부 및 재발 방지 (`~/agent-feedback.sqlite3`)

- **도구**: `~/session-tools/record-feedback` (세션 시작 시 `record-feedback hook session-start`로 재발 패턴 요약이 주입된다).
- **기록 (`add`)**: 사용자에게 지적을 받거나 스스로 실수를 발견(`--kind self_observed`)하면 그 턴 안에 한 건당 한 행으로 기록한다.
  - 필수 항목: `--agent` claude|codex|agy, `--session` 현재 세션 ID, `--kind` (`user_correction` 등), `--category` (`verification`, `reporting`, `instruction_following`, `tool_misuse`, `environment` 등), `--quote` 사용자 원문, `--rule` 어긴 규칙 위치(파일·절), `--happened`, `--expected`, `--remedy`, `--key` 패턴 키(기존 목록: `record-feedback patterns --all`, 신규 시 `--title`), `--calls` 관련 도구 호출 ID(xr `execs.tool_use_id` / 세션 메타DB `exec_events.call_id`, 없으면 `--no-calls '<이유>'`).
- **종결 (`fix` · `resolve`)**: 발생 1건과 패턴 묶음은 따로 닫는다.
  - 사건 수습: `record-feedback fix <발생 id> --ref <고친 곳>`
  - 재발 방지: `record-feedback resolve <패턴 id> --layer script|hook --ref <방지책 위치>` (코드·검사·래퍼·hook으로 막을 수 있으면 코드로 막고, 글 `memory`·`rule`로 닫으려면 `--why-not-code '<이유>'` 필요).
  - 재발 시 패턴이 자동으로 다시 열리며 더 높은 층(`memory < rule < script < hook`)으로 막아야 한다. 재발 시도가 3회면 사용자에게 묻는다.
- **조회**: `record-feedback patterns`(열린 패턴), `record-feedback show <패턴 id>`(상세), `record-feedback calls <발생 id>`(연결된 exec 기록).

## 5. 전역 `just` 레시피

- **설정 위치**: [~/.config/just/justfile](__HOME__/.config/just/justfile) 및 용도별 묶음 `~/.config/just/<묶음>/mod.just` (루트에서 `mod <묶음>`으로 선언, 묶음 전용 스크립트도 같은 폴더에 배치).
- **실행**: `just -g`(fzf 선택) 또는 `just -g <묶음> <recipe>`.
- **작성 규칙**: 묶음 recipe는 묶음 폴더에서 실행되므로 현재 디렉터리를 대상으로 하면 `[no-cd]`를 붙이고, `just -g` 선택 목록에 보이도록 인자에는 기본값을 둔다. 추가·수정 전 `just -g --list --list-submodules`로 기존 recipe를 확인한다.
