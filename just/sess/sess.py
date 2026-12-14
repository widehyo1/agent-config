#!/usr/bin/env python3
"""세션 메타DB(~/claude-session-info.sqlite3, ~/codex-session-info.sqlite3, ~/agy-session-info.sqlite3) 읽기 전용 조회.

  sess.py <claude|codex|agy> find  <낱말들> <n> <cwd> <since>
  sess.py <claude|codex|agy> msgs  <세션> <글자 수> <role> <from> <grep>
  sess.py <claude|codex|agy> execs <명령 일부> <세션> <since> <n> <출력 글자 수>
  sess.py <claude|codex|agy> call  <call_id 앞부분 | exec_key>
  sess.py <claude|codex|agy> sql   <SQL>
  sess.py <claude|codex|agy> schema

조회 전에 `select-<agent>-session index`로 색인을 갱신한다(SESS_NO_INDEX=1이면 건너뜀).
세션 인자: session_key 숫자 | 세션 ID 앞부분 | latest | current(CLAUDE_CODE_SESSION_ID).
두 DB는 컬럼이 다르다(codex에는 title, 하위 세션 컬럼, called_at·result_at이 없다). 없는 컬럼은 빈칸으로 낸다.
"""
import os
import sqlite3
import subprocess
import sys

DBS = {
    "claude": ("~/claude-session-info.sqlite3", "select-claude-session"),
    "codex": ("~/codex-session-info.sqlite3", "select-codex-session"),
    "agy": ("~/agy-session-info.sqlite3", "select-agy-session"),
}


def die(msg, code=1):
    print(msg, file=sys.stderr)
    sys.exit(code)


def connect(agent):
    if agent not in DBS:
        die(f"agent는 claude, codex 또는 agy: {agent}", 2)
    path, indexer = DBS[agent]
    path = os.path.expanduser(path)
    if os.environ.get("SESS_NO_INDEX") != "1":
        try:
            r = subprocess.run([indexer, "index"], capture_output=True, text=True, timeout=300)
        except (OSError, subprocess.TimeoutExpired) as e:
            die(f"색인 갱신 실패({indexer} index): {e}", 3)
        if r.returncode != 0:
            die(f"색인 갱신 실패({indexer} index, 종료 코드 {r.returncode}): {r.stderr.strip()[-300:]}", 3)
    if not os.path.exists(path):
        die(f"DB가 없다: {path}", 3)
    con = sqlite3.connect(f"file:{path}?mode=ro", uri=True)
    con.row_factory = sqlite3.Row
    return con


def cols(con, table):
    return {r["name"] for r in con.execute(f"select name from pragma_table_info('{table}')")}


def col(have, name, alias=None, prefix=""):
    """있는 컬럼이면 그대로, 없으면 NULL."""
    alias = alias or name
    return f"{prefix}{name} as {alias}" if name in have else f"NULL as {alias}"


def local(ts):
    """UTC ISO 시각을 로컬 시각 식으로."""
    return f"strftime('%m-%d %H:%M:%S', {ts}, 'localtime')"


def oneline(s, n):
    s = " ".join((s or "").split())
    return s if n <= 0 or len(s) <= n else s[: n - 1] + "…"


def clip(s, n):
    s = s or ""
    return s if n <= 0 or len(s) <= n else s[:n] + f"\n… (+{len(s) - n}자)"


def tail(s, n):
    s = s or ""
    return s if n <= 0 or len(s) <= n else f"(앞 {len(s) - n}자 생략) …" + s[-n:]


def resolve_session(con, s):
    """세션 인자를 sessions 행 하나로."""
    if s in ("", "current"):
        sid = os.environ.get("CLAUDE_CODE_SESSION_ID")
        if not sid:
            die("current: CLAUDE_CODE_SESSION_ID가 없다. session_key·세션 ID·latest를 준다", 2)
        s = sid
    if s == "latest":
        row = con.execute("select * from sessions where is_subsession = 0 order by timestamp desc limit 1").fetchone()
    elif s.isdigit():
        row = con.execute("select * from sessions where session_key = ?", (int(s),)).fetchone()
    else:
        rows = con.execute("select * from sessions where id like ? || '%' order by is_subsession, timestamp desc limit 2", (s,)).fetchall()
        if len(rows) == 2 and rows[0]["id"] != rows[1]["id"]:
            die(f"세션 ID 앞부분이 여럿과 맞는다: {s}", 2)
        row = rows[0] if rows else None
    if row is None:
        die(f"세션이 없다: {s}", 1)
    return row


def session_header(row):
    d = dict(row)
    title = d.get("title") or oneline(d.get("first_message"), 80)
    print(f"== session {d['session_key']} {d['id']} {d.get('timestamp') or ''} {d.get('cwd') or ''}")
    print(f"== {title}")


def cmd_find(con, q, n="20", cwd="", since=""):
    have = cols(con, "sessions")
    where, args = ["1=1"], []
    words = q.split()
    if words:
        match = " AND ".join('"' + w.replace('"', '""') + '"*' for w in words)
        where.append("s.session_key in (select rowid from sessions_fts where sessions_fts match ?)")
        args.append(match)
    if cwd:
        where.append("s.cwd like '%' || ? || '%'")
        args.append(os.environ.get("SESS_PWD", os.getcwd()) if cwd == "." else cwd)
    if since:
        where.append("s.timestamp >= ?")
        args.append(since)
    sql = f"""
      select s.session_key, s.id, {local('s.timestamp')} ts, s.cwd, s.is_subsession,
             {col(have, 'title', prefix='s.')}, {col(have, 'agent_type', prefix='s.')}, s.first_message,
             (select count(*) from message_events m where m.session_key = s.session_key) msgs,
             (select count(*) from exec_events e where e.session_key = s.session_key) execs
      from sessions s where {' and '.join(where)}
      order by s.timestamp desc limit ?"""
    rows = con.execute(sql, args + [int(n)]).fetchall()
    print("key\tid\ttime\tmsgs\texecs\tcwd\ttitle")
    home = os.path.expanduser("~")
    for r in rows:
        title = r["title"] or oneline(r["first_message"], 70)
        if r["is_subsession"]:
            title = f"[sub:{r['agent_type'] or ''}] {title}"
        print(f"{r['session_key']}\t{(r['id'] or '')[:8]}\t{r['ts']}\t{r['msgs']}\t{r['execs']}\t{(r['cwd'] or '').replace(home, '~')}\t{oneline(title, 90)}")
    print(f"-- {len(rows)}건", file=sys.stderr)
    return 0 if rows else 1


def cmd_msgs(con, session="current", n="600", role="", frm="0", grep=""):
    row = resolve_session(con, session)
    session_header(row)
    where, args = ["session_key = ?", "event_index >= ?"], [row["session_key"], int(frm)]
    if role:
        where.append("role = ?")
        args.append(role)
    if grep:
        where.append("content like '%' || ? || '%'")
        args.append(grep)
    rows = con.execute(f"select event_index, role, content from message_events where {' and '.join(where)} order by event_index", args).fetchall()
    for r in rows:
        print(f"\n#### {r['event_index']} {r['role']}")
        print(clip(r["content"], int(n)))
    print(f"-- {len(rows)}건", file=sys.stderr)
    return 0 if rows else 1


def cmd_execs(con, q="", session="", since="", n="30", out="0"):
    have = cols(con, "exec_events")
    where, args = ["1=1"], []
    if q:
        where.append("e.command like '%' || ? || '%'")
        args.append(q)
    if session:
        row = resolve_session(con, session)
        session_header(row)
        where.append("e.session_key = ?")
        args.append(row["session_key"])
    if since:
        if "called_at" not in have:
            die("이 DB의 exec_events에는 called_at이 없어 since를 쓸 수 없다", 2)
        where.append("e.called_at >= ?")
        args.append(since)
    ts = local("e.called_at") if "called_at" in have else "NULL"
    dur = "round((julianday(e.result_at) - julianday(e.called_at)) * 86400, 1)" if "result_at" in have else "NULL"
    sql = f"""
      select * from (
        select e.exec_key, e.session_key, e.event_index, e.call_id, e.name, {ts} ts, {dur} dur, e.command, e.output
        from exec_events e where {' and '.join(where)} order by e.exec_key desc limit ?
      ) order by exec_key"""
    rows = con.execute(sql, args + [int(n)]).fetchall()
    out = int(out)
    print("exec_key\tsession\ttime\tsec\tcall_id\tcommand")
    for r in rows:
        dur_s = "" if r["dur"] is None else r["dur"]
        print(f"{r['exec_key']}\t{r['session_key']}\t{r['ts'] or ''}\t{dur_s}\t{r['call_id'] or ''}\t{oneline(r['command'], 200)}")
        if out > 0:
            for line in tail(r["output"], out).splitlines():
                print("    | " + line)
    print(f"-- {len(rows)}건(최근 {n}건까지)", file=sys.stderr)
    return 0 if rows else 1


def cmd_call(con, ident):
    have = cols(con, "exec_events")
    if ident.isdigit():
        rows = con.execute("select * from exec_events where exec_key = ?", (int(ident),)).fetchall()
    else:
        rows = con.execute("select * from exec_events where call_id like ? || '%' limit 2", (ident,)).fetchall()
    if not rows:
        die(f"호출이 없다: {ident}", 1)
    if len(rows) > 1:
        die(f"call_id 앞부분이 여럿과 맞는다: {ident}", 2)
    r = dict(rows[0])
    print(f"== exec {r['exec_key']} session {r['session_key']} ({r['session_id']}) event {r['event_index']}")
    print(f"== call_id {r['call_id']} {r['kind']}/{r['name']}")
    if "called_at" in have:
        print(f"== called_at {r['called_at']} result_at {r['result_at']}")
    print("\n#### command")
    print(r["command"])
    print("\n#### output")
    print(r["output"])
    return 0


def cmd_sql(con, query):
    cur = con.execute(query)
    if cur.description is None:
        return 0
    print("\t".join(d[0] for d in cur.description))
    n = 0
    for row in cur:
        print("\t".join("" if v is None else str(v).replace("\t", " ").replace("\n", "\\n") for v in row))
        n += 1
    print(f"-- {n}건", file=sys.stderr)
    return 0


def cmd_schema(con):
    for t in ("sessions", "message_events", "exec_events", "source_files"):
        n = con.execute(f"select count(*) from {t}").fetchone()[0]
        names = ", ".join(r["name"] for r in con.execute(f"select name from pragma_table_info('{t}') order by cid"))
        print(f"{t} ({n}행): {names}")
    print("sessions_fts (rowid = session_key): user_content, agent_content, exec_command, exec_output")
    return 0


def main(argv):
    if len(argv) < 3 or argv[2] not in COMMANDS:
        die(__doc__, 2)
    con = connect(argv[1])
    try:
        return COMMANDS[argv[2]](con, *argv[3:])
    except sqlite3.Error as e:
        die(f"SQL 오류: {e}", 1)
    except BrokenPipeError:
        return 0


COMMANDS = {"find": cmd_find, "msgs": cmd_msgs, "execs": cmd_execs, "call": cmd_call, "sql": cmd_sql, "schema": cmd_schema}

if __name__ == "__main__":
    sys.exit(main(sys.argv))
