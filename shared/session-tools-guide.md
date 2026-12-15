# 세션 도구 조사 및 작성 가이드

세션에서 반복하는 작업을 찾고 현재 작업 디렉터리에서 다시 쓸 수 있는 경우에만 `session-tools/`에 도구로 만든다. 기존 프로젝트 지침과 기존 스크립트를 먼저 확인하고, 일회성 명령이나 단순한 확인 명령까지 모두 스크립트화하지 않는다.

## 인덱스와 세션 조사

`scs`는 대화형 셸의 `select-codex-session` 별칭이다. 일반적으로 `scs`를 열면 기본 인덱스 `~/codex-session-info.sqlite3`를 갱신한다. 비대화형 셸이나 별칭이 없는 환경에서는 `select-codex-session`을 직접 호출한다. 필요하면 `select-codex-session index`로 갱신하고 `select-codex-session index --help`로 옵션을 확인한다. 인덱스 갱신은 DB를 변경하므로 읽기 전용 조사가 필요할 때는 기존 인덱스를 그대로 쓴다. 인덱스는 스냅샷이므로 마지막 갱신 이후 세션은 빠질 수 있다.

아래 SQL에서 디렉터리는 조사 대상의 실제 세션 시작 작업 디렉터리로 바꾼다. SQLite CLI의 `.parameter`는 SQL 문자열이므로 경로에 작은따옴표가 있으면 SQL 규칙에 맞게 두 번 써야 한다. `sessions.cwd`는 세션 시작 위치이지 개별 명령의 실제 작업 디렉터리가 아니다. 하위 디렉터리, worktree, 명령별 `workdir` 또는 셸의 `cd`는 별도로 확인한다.

```sh
sqlite3 -readonly ~/codex-session-info.sqlite3
```

```sql
.parameter init
.parameter set @cwd "'/절대/경로/세션-디렉터리'"
.headers on
.mode column
SELECT s.cwd, COUNT(*) AS calls, COUNT(DISTINCT s.session_key) AS sessions
FROM sessions AS s JOIN exec_events AS e USING (session_key)
WHERE s.cwd = @cwd
GROUP BY s.cwd;

-- 동일한 저장 원문을 우선 찾는다. 두 세션 이상인 후보를 우선 검토한다.
SELECT COUNT(*) AS calls, COUNT(DISTINCT e.session_key) AS sessions,
       e.command
FROM sessions AS s JOIN exec_events AS e USING (session_key)
WHERE s.cwd = @cwd
GROUP BY e.command
HAVING COUNT(*) > 1
ORDER BY sessions DESC, calls DESC
LIMIT 30;
```

`exec_events.command`는 셸 명령만이 아니라 `tools.exec_command` 등을 호출하는 JavaScript 원문일 수 있고, 하나의 이벤트에 여러 명령이 들어갈 수도 있다. 따라서 원문 일치 횟수는 셸 명령 빈도와 다르다. `write_stdin` 폴링, 도구 옵션과 세션 ID 때문에 생기는 중복 또는 차이를 제외하고, 관심 작업의 키워드로 서로 다른 원문도 찾아 사람이 비교한다. 예를 들어 다음 쿼리에서 `@needle`을 작업에 맞게 바꾼다. `instr`는 리터럴 부분 문자열 검색이다.

```sql
.parameter set @needle "'git diff'"
SELECT s.id, s.path, e.event_index, e.command
FROM sessions AS s JOIN exec_events AS e USING (session_key)
WHERE s.cwd = @cwd AND instr(e.command, @needle) > 0
ORDER BY s.timestamp DESC, e.event_index
LIMIT 100;
```

필요한 사례의 앞뒤 요청과 결과는 `just -g sess msgs`·`execs`·`call`로 확인한다. 메타DB에 없는 세부만 `s.path` 원문에서 필요한 범위로 확인한다. `select-codex-session replay`와 `scs`는 사람을 위한 TUI다. 출력에 접근 정보나 개인 데이터가 있을 수 있으므로 조사 결과와 스크립트에 비밀값이나 불필요한 원문을 복사하지 않는다.

## Claude Code 세션 조사

Claude Code 세션은 `select-claude-session index`로 갱신하고 `just -g sess`로 조사한다. `scss`는 사람이 쓰는 대화형 별칭이고 기본 인덱스는 `~/claude-session-info.sqlite3`이다. `sessions`와 `exec_events`의 공통 컬럼은 위 SQL에서 DB 경로만 바꿔 쓸 수 있다.

```sh
sqlite3 -readonly ~/claude-session-info.sqlite3
```

Codex 인덱스와 다른 점은 다음과 같다.

- `exec_events`에는 `Bash` 도구 호출만 들어가고 `command`는 셸 명령 원문이다. `Read`, `Edit` 등 인덱스에 없는 도구 호출은 원문의 필요한 범위를 확인한다.
- 서브에이전트 세션도 `sessions`에 들어간다. 메인 세션만 셀 때는 `s.is_subsession = 0` 조건을 추가하고, 서브에이전트의 부모는 `parent_session_id`, 종류는 `agent_type`으로 확인한다.

## Antigravity CLI (agy) 세션 조사

Antigravity CLI(`agy`) 세션은 `select-agy-session index`로 갱신한 뒤 `SESS_NO_INDEX=1 just -g sess find "" agy` 등 `sess` 레시피로 조사한다. 기본 인덱스는 `~/agy-session-info.sqlite3`이다. `agent`에 `agy`를 명시하고 세션은 `latest`·세션 ID 앞부분·`session_key`로 지정한다. 메타DB에 없는 세부는 원문의 필요한 범위를 확인한다. `replay`는 사람이 사용하는 TUI다. `sessions`와 `exec_events`의 공통 컬럼은 위 SQL에서 DB 경로만 바꿔 사용할 수 있다.

```sh
sqlite3 -readonly ~/agy-session-info.sqlite3
```

- 기본 데이터 디렉터리는 `~/.gemini/antigravity-cli`이며, 인덱스에는 유효한 세션과 `exec_events`, 서브세션이 모두 저장된다.
- 서브세션 표시 여부(`--include-subsessions`) 등은 인덱스 내용이 아니라 selector 옵션으로 제어한다.

## 후보 검증과 구현

1. 같은 목적의 명령이 여러 번 등장하는지, 서로 다른 세션에서도 쓰였는지 확인한다. 원문이 달라도 실제 작업과 결과가 같은지 살피고, 폴링이나 실패 후 재시도를 독립적인 수요로 세지 않는다. 횟수만으로 결정하지 말고 반복 비용과 다음 사용 가능성을 함께 판단한다.
2. 대표 사례에서 명령의 실제 작업 경로, 입력과 출력, 성공 여부, 전제 조건, 부작용을 원본 세션과 현재 환경에서 확인한다. 세션 기록은 오래되었거나 실패한 명령을 포함할 수 있다. 기존 도구나 프로젝트 명령이 이미 해결하는지도 확인한다.
3. 공통 절차만 추출해 해당 세션 디렉터리의 `session-tools/`에 목적이 드러나는 이름으로 작성한다. 경로와 환경별 값은 인자나 명시적인 설정으로 받으며, 임시 경로·세션 ID·자격 증명을 하드코딩하지 않는다. 파일명에 공백이 있어도 동작하도록 인자를 안전하게 전달하고, 호출 위치에 의존하지 않도록 기준 경로를 명확히 한다.
4. 사용법, 필수 의존성, 입력·출력 및 부작용을 `--help` 또는 인접 문서에 적는다. 실패 시 0이 아닌 종료 상태와 알아볼 수 있는 오류를 제공하고, 읽기 전용 검사를 기본으로 삼는다. 변경이나 삭제가 필요한 도구는 그 동작을 명시하고 가능한 경우 미리보기와 명시적 실행 옵션을 제공한다.
5. 대표 입력과 경계 사례를 안전한 임시 데이터 또는 읽기 전용 대상에서 실행해 기존 절차와 결과 및 종료 상태를 비교한다. 실제 외부 시스템 변경이 필요한 검증은 권한과 영향을 확인한 뒤 수행한다. 의미 있는 재사용 사례가 확인되지 않으면 스크립트를 만들지 않는다.

Python 도구는 전역 설치하지 않고 `./uv_toolbox/`를 이용한다. Node 도구는 nvm 기반, Rust 도구는 cargo 기반으로 사용한다. 두 목록을 식별자로 비교할 때는 `__HOME__/.cli/awk/diff.awk`를 변형해 사용한다.
