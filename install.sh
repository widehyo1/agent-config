#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="all"

usage() {
  cat <<'EOF'
Usage: ./install.sh [--agent all|claude|codex|agy] [--with-shared]

Options:
  --agent <name>   설치할 에이전트 지침 (기본: all)
  --with-shared    ~/.config/just 및 ~/session-tools 도 함께 심링크
  -h, --help       도움말 출력
EOF
}

WITH_SHARED=0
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
