#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="all"
WITH_SHARED=0
DOCTOR=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [--agent all|claude|codex|agy] [--with-shared] [--doctor]

Options:
  --agent <name>   설치할 에이전트 지침 (기본: all)
  --with-shared    ~/.config/just 및 ~/session-tools 도 함께 심링크
  --doctor         표준 저장소 경로(~/gitclone/{xr,agent-guards}, ~/lab) 및 도구 점검
  -h, --help       도움말 출력
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --agent)
      TARGET="${2:-}"
      shift 2
      ;;
    --with-shared)
      WITH_SHARED=1
      shift
      ;;
    --doctor)
      DOCTOR=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

run_doctor() {
  local missing=0
  echo "[doctor] repositories:"
  for d in "$HOME/gitclone/xr" "$HOME/gitclone/agent-guards" "$HOME/lab"; do
    if [[ -d "$d" ]]; then
      echo "  ok      $d"
    else
      echo "  missing $d"
      missing=1
    fi
  done
  echo "[doctor] binaries:"
  for b in xr just select-agy-session select-claude-session select-codex-session duckdb rg fd; do
    if command -v "$b" >/dev/null 2>&1; then
      echo "  ok      $b"
    else
      echo "  missing $b"
      missing=1
    fi
  done
  return "$missing"
}

install_shared_assets() {
  mkdir -p "$HOME/.config" "$HOME/session-tools"
  if [[ -d "$HOME/.config/just" && ! -L "$HOME/.config/just" ]]; then
    echo "[shared] skip ~/.config/just (already exists as directory; backup & remove manually to symlink)"
  else
    ln -sfn "$REPO_ROOT/just" "$HOME/.config/just"
    echo "[shared] ~/.config/just -> $REPO_ROOT/just"
  fi
  for f in artifact-share record-feedback run-long; do
    ln -sfn "$REPO_ROOT/session-tools/$f" "$HOME/session-tools/$f"
  done
  ln -sfn "$REPO_ROOT/session-tools/tests" "$HOME/session-tools/tests"
  echo "[shared] linked ~/session-tools/{artifact-share,record-feedback,run-long,tests}"
}

if [[ "$DOCTOR" -eq 1 ]]; then
  run_doctor
  exit $?
fi

if [[ "$WITH_SHARED" -eq 1 ]]; then
  install_shared_assets
fi

case "$TARGET" in
  all)
    "$REPO_ROOT/agents/claude/install.sh"
    "$REPO_ROOT/agents/codex/install.sh"
    "$REPO_ROOT/agents/agy/install.sh"
    ;;
  claude|codex|agy)
    "$REPO_ROOT/agents/$TARGET/install.sh"
    ;;
  *)
    echo "Invalid --agent: $TARGET" >&2
    exit 2
    ;;
esac
