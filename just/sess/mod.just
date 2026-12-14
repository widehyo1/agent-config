# 세션 메타DB(~/claude-session-info.sqlite3, ~/codex-session-info.sqlite3, ~/agy-session-info.sqlite3) 읽기 전용 조회. 조회 전에 색인을 갱신한다(SESS_NO_INDEX=1이면 건너뜀).
# agent: claude | codex | agy. 세션 인자: session_key 숫자 | 세션 ID 앞부분 | latest | current(지금 Claude 세션).
# 두 DB는 컬럼이 다르다(codex에는 title·하위 세션 컬럼·called_at이 없다). 컬럼은 `just -g sess schema`로 본다.

sess_py := "python3 -I " + quote(source_directory() / "sess.py")

# 낱말로 세션 찾기(대화·명령·출력 전문 검색, 낱말은 앞부분 일치·AND). q 비우면 최근 세션. cwd: 경로 일부, `.`이면 지금 디렉터리. since: UTC ISO 하한(예: 2026-12-09)
[no-cd]
find q="" agent="claude" n="20" cwd="" since="":
    @SESS_PWD="$PWD" {{ sess_py }} {{ quote(agent) }} find {{ quote(q) }} {{ quote(n) }} {{ quote(cwd) }} {{ quote(since) }}

# 세션 하나의 대화를 순서대로. n: 메시지마다 보일 글자 수(0이면 전부). role: user | agent | 빈칸. from: 시작 event_index. grep: 내용 일부
msgs session="current" agent="claude" n="600" role="" from="0" grep="":
    @{{ sess_py }} {{ quote(agent) }} msgs {{ quote(session) }} {{ quote(n) }} {{ quote(role) }} {{ quote(from) }} {{ quote(grep) }}

# 명령 문자열 일부로 도구 호출 찾기(최근 n건, 오래된 것부터). session 비우면 전체 세션. since: UTC ISO 하한(claude만). out: 출력 끝부분 글자 수(0이면 생략)
execs q="" agent="claude" session="" since="" n="30" out="0":
    @{{ sess_py }} {{ quote(agent) }} execs {{ quote(q) }} {{ quote(session) }} {{ quote(since) }} {{ quote(n) }} {{ quote(out) }}

# 도구 호출 하나의 명령과 출력 전체. id: call_id 앞부분 | exec_key 숫자(execs의 첫 칸)
call id agent="claude":
    @{{ sess_py }} {{ quote(agent) }} call {{ quote(id) }}

# SQL 직접 실행(읽기 전용 접속, 탭 구분 출력)
sql query agent="claude":
    @{{ sess_py }} {{ quote(agent) }} sql {{ quote(query) }}

# 테이블별 컬럼과 행 수
schema agent="claude":
    @{{ sess_py }} {{ quote(agent) }} schema
