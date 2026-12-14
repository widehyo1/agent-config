# 개인 CLI 도구 · 유틸리티 목록

에이전트가 로컬 작업에서 우선 활용할 수 있는 사용자 제작 도구 및 자주 쓰는 CLI 도구 목록.
비대화형 셸에서는 셸 `alias`가 확장되지 않으므로 원 명령어 이름을 사용한다.

## 1. 자주 쓰는 범용 CLI 도구

| 도구 | 위치 / 진입점 | 용도 |
|---|---|---|
| `duckdb` | `/Users/widehyo/.local/bin/duckdb` | CSV·Parquet·JSONL 등 로컬 데이터 SQL 질의 및 변환 |
| `rg` | `/opt/homebrew/bin/rg` | 고속 텍스트·코드 패턴 검색 (`ripgrep`) |
| `fd` | `/opt/homebrew/bin/fd` | 고속 파일·디렉터리 탐색 |
| `xlsx2csv` (`x2c`) | `/Users/widehyo/.local/bin/xlsx2csv` | Excel(`.xlsx`) 시트를 CSV로 변환 |
| `csvkit` (`csvcut`, `csvstat`, `csvlook` 등) | `/Users/widehyo/uv_toolbox/.venv/bin/` | CSV 컬럼 추출·통계·표 출력 (`~/.cli/bin/csvcolumns`, `csvcounts`에서도 사용) |

## 2. `~/.cli` 개인 스크립트·바이너리

### `~/.cli/bin/`
- **줄/텍스트 필터**: `all-terms`(`ats`), `none-terms`(`nts`), `grepline`, `linebetween`, `linecut`, `remove-blank`
- **JSON / CSV / 토큰**: `jqpaths`(JSON 키 경로 추출), `csvcolumns`, `csvcounts`, `csv2parquet`, `parse-jwt`
- **Git / GitHub**: `fetch-gh-issue`, `fetch-gh-pr`, `git-diff-reflog`, `git-logd`
- **기타**: `dryrun`(드라이런 래퍼), `descendant`(CSS selector 직계 자손 태그 출력)

### `~/.cli/awk/`
- **비교·정리**: `diff.awk`(식별자 기반 두 목록 비교), `drop_dupline.awk`, `discard_ansi_escape_sequence.awk`, `swap_camel_snake.awk`
- **CSV·표 변환**: `csv_to_json.awk`, `csv_to_mdtable.awk`, `csv_to_insert_sql.awk`, `csv2createsql.awk`, `df_to_csv.awk`, `transpose.awk`
- **로그·DDL·분석**: `extract_latency_log.awk`, `parse_perf_log.awk`, `parse_perf_log_simple.awk`, `oracle_desc_to_postgresql_ddl.awk`, `describe_listening_tcp_port.awk`, `git_changed.awk`

### `~/.cli/shell/`
- **Git**: `git_commit_hist.sh`, `git_diff_old_ref.sh`, `gitcheck.sh`
- **유틸**: `dryrun-trace.sh`, `generate_refs.sh`, `makecompare.sh`, `makesavepoint.sh`, `sed_quote.sh`

## 3. Cargo 설치 본인 제작 도구 (`~/.cargo/bin/`)

| 명령어 | alias | 용도 |
|---|---|---|
| `select-agy-session` | `sas` | Antigravity CLI(`agy`) 세션 메타DB 색인(`index`)·재생(`replay`)·TUI 선택 |
| `select-claude-session` | `scss` | Claude Code 세션 메타DB 색인·재생·TUI 선택 |
| `select-codex-session` | `scs` | Codex 세션 메타DB 색인·재생·TUI 선택 |
| `xr`, `xj` | — | 에이전트 실행 이력·로그 추적 및 조회 (`/Users/widehyo/gitclone/xr`) |
| `dump-json-refs`, `profile-json-refs` | — | JSON `$ref` 덤프 및 프로파일링 |
| `analyze-qdirstat-diff` | `aqd` | `qdirstat` 디스크 스냅샷 비교 |
| `ls-lr-analyzer` | `llr` | `ls -lR` 디렉터리 스냅샷 분석 |
| `rs-treemap` | — | 디스크/트리맵 분석 |
| `markdown-preview-desktop` | `mpd` | 마크다운 데스크톱 미리보기 |
