# agent-config

Claude Code, Codex, Antigravity CLI(`agy`)에서 공통으로 쓰는 전역 에이전트 지침, 전역 `just` 레시피, `session-tools`를 머신 간 이식 가능하게 관리하는 저장소.

## 구조

- `shared/`: 모든 에이전트 공통 지침 및 참조 문서 (`AGENTS.md`, `personal-tools.md`, `local-tools-source-map.md`, `session-tools-guide.md`)
- `agents/{claude,codex,agy}/`: 에이전트별 전용 `AGENTS.md` 및 개별 `install.sh`
- `just/`: `~/.config/just/` 전역 레시피 (`artifact`, `mac`, `sess`)
- `session-tools/`: 공용 실행·기록 도구 (`record-feedback`, `run-long`, `artifact-share`)

## 설치 및 복원

```sh
# 전체 에이전트 + 공용 도구/just 링크
./install.sh --agent all --with-shared

# 특정 에이전트만 설치
./agents/claude/install.sh
./agents/codex/install.sh
./agents/agy/install.sh
```
