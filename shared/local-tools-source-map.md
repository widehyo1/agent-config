# 로컬 에이전트 도구·실험 저장소 소스맵 (`xr` · `lab` · `agent-guards`)

- 작성일: 2026-12-14
- 대상: `__HOME__/gitclone/xr`, `__HOME__/lab`, `__HOME__/gitclone/agent-guards`
- 목적: 에이전트 실행 기록(`xr`), 실험실(`lab`), 훅 기반 실수 방지 가드(`agent-guards`)의 파일 위치와 역할을 한곳에서 바로 찾도록 정리한다.

## 1. 한눈에

| 구분 | 경로 | 역할 | 진입점·명령 |
|---|---|---|---|
| **xr** | `__HOME__/gitclone/xr` | 에이전트 Bash 호출·감독 실행 메타정보·로그 기록 및 `xj` 조회 CLI | `xr`, `xj` (`just install`, `just hooks`) |
| **lab** | `__HOME__/lab` | 터미널·GUI 키 입력·실행 기록·지연 탐지 등 독립 실험 모음 | 실험별 폴더 내 가이드/스크립트 |
| **agent-guards** | `__HOME__/gitclone/agent-guards` | 지적 장부(`record-feedback`)의 재발 패턴을 코드로 차단하는 hook 모음 | Claude: `just install`, `just check`; Codex: `just codex-install`, `just codex-check` |

## 2. `xr` (`__HOME__/gitclone/xr`)

에이전트 명령 메타정보를 날짜별 JSONL spool에 남기고 `xj`와 DuckDB 뷰로 조회한다.

Codex 설치는 `just install` 후 `just hooks codex`다. hook 등록 후 Codex `/hooks`에서 신뢰 승인한다. Codex hook에서 종료 코드를 알 수 없는 명령은 `exited`로 기록하며, 정확한 종료 코드가 필요하면 `xr run`을 쓴다.

| 경로 | 맡는 일 |
|---|---|
| `README.md` | 전체 구조, A(hook)/B(`xr run`) 기록 경로, 설치·`xr run`·감독 연동 설명 |
| `src/main.rs` | `xr` CLI 본체 (hook 처리, `run`/`begin`/`end`, 실행 상태·로그 관리) |
| `justfile` | 빌드·설치(`just doctor`, `just install`, `just hooks`, `just unhooks`) |
| `share/justfile`, `share/xj` | `$XR_HOME`(`~/.xr`)에 설치되는 `xj` 조회 레시피(`ps`, `log`, `grep`, `show`, `script`, `serve`, `doctor`) |
| `share/spool.sql`, `share/views.sql` | DuckDB spool 적재 및 조회 뷰 정의 |
| `share/dashboard.html`, `share/io.xr.watch.plist` | `xj serve` 웹 대시보드 및 watch launchd plist |
| `contrib/supervisor_example.py` | `xr begin` / `xr end`를 호출하는 외부 감독 스크립트 최소 예시 |
| `docs/schema.md`, `docs/plans/` | 메타 스키마 문서 및 설계·계획 문서 |
| `tests/` | 통합 테스트 |

## 3. `lab` (`__HOME__/lab`)

기능 검증 및 OS/터미널/파이프라인 단위 실험 디렉터리.

| 경로 | 맡는 일 |
|---|---|
| `AGENTS.md` | GUI 키 주입·터미널/IME 실험 전 격리 절차 숙지 지침 |
| `gui-key-injection-isolation/` | GUI 키 주입 격리 절차(`GUIDE.md`) 및 관련 자료 |
| `2026-11-22-ghostty-password-input/` | Ghostty 비밀번호 입력 동작 실험 |
| `2026-12-10-exec-record-improvement/` | 실행 기록(exec record) 개선 실험 |
| `2026-12-10-refine-processing-time/` | 정제 처리 시간 관련 실험 |
| `2026-12-10-stalled-wait-detection/` | 멈춘 대기(stalled wait) 탐지 실험 |
| `2026-12-10-youtube-access/` | YouTube 접근 관련 실험 |

## 4. `agent-guards` (`__HOME__/gitclone/agent-guards`)

`~/session-tools/record-feedback` 장부에서 반복된 에이전트 실수를 PreToolUse/Stop hook으로 차단·경고한다.

| 경로 | 맡는 일 |
|---|---|
| `README.md` | 가드 목록, `# guard-ok:<규칙> <이유>` 우회 규칙(`merge` 제외), 규칙 추가 절차 |
| `justfile` | Claude 검증·설치와 Codex의 `codex-install`, `codex-test`, `codex-check` 레시피 |
| `hooks/deny-bash.py` | PreToolUse(Bash) 가드: 제자리 편집, 대화형 실행, 가려진 실패, PR·MR 병합, DB 타임아웃 및 세션 원문 스캔 방지 |
| `scripts/codex_install.py`, `scripts/codex_check.py` | Codex hook 보존·등록 및 설치본 등록 확인. 설치 후 `/hooks` 신뢰 승인 필요 |
| `hooks/stop-verify-claim.py` | Stop 훅: Bash 호출 없이 확인·반영 주장 시 경고(#1, #9) |
| `tests/test_deny_bash.py` | `DENY`/`ALLOW` 케이스 기반 `deny-bash.py` 단위 테스트 |
| `tests/test_stop_verify_claim.py` | `stop-verify-claim.py` 단위 테스트 |
| `tests/registered.py` | `~/.claude/settings.json` hook 등록 여부 확인 |
