# Codex 전용 지침

## Codex 세션 조사 (`select-codex-session`)

- 메타DB 갱신: `select-codex-session index` (→ `~/codex-session-info.sqlite3`)
- `just -g sess` 조회 시 두 번째 인자에 `codex`를 지정한다(예: `just -g sess find "" codex 20 .`, `just -g sess schema codex`).
- Codex 인덱스(`~/codex-session-info.sqlite3`)에는 `title`, 하위 세션 컬럼(`is_subsession`, `parent_session_id`, `agent_type`), `called_at`·`result_at`이 없다.
- `record-feedback add` 기록 시 `--agent codex`를 지정한다.

## 샌드박스와 세션 색인

- 세션 색인과 피드백 장부는 홈 디렉터리에 기록한다. 쓰기가 샌드박스에서 차단되면 승인된 샌드박스 밖 실행이 필요하다.
