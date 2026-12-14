# Codex 전용 지침

## Codex 세션 조사 (`select-codex-session`)

- 메타DB 갱신: `select-codex-session index` (→ `~/codex-session-info.sqlite3`)
- `just -g sess` 조회 시 두 번째 인자에 `codex`를 지정한다(예: `just -g sess find "" codex 20 .`, `just -g sess schema codex`).
- Codex 인덱스(`~/codex-session-info.sqlite3`)에는 `title`, 하위 세션 컬럼(`is_subsession`, `parent_session_id`, `agent_type`), `called_at`·`result_at`이 없다.
- `record-feedback add` 기록 시 `--agent codex`를 지정한다.
