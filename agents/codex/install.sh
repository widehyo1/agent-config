#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"

mkdir -p "$CODEX_HOME"

{
  cat "$REPO_ROOT/shared/AGENTS.md"
  printf '\n---\n\n'
  cat "$SCRIPT_DIR/AGENTS.md"
} > "$CODEX_HOME/AGENTS.md"

ln -sfn "$REPO_ROOT/shared/session-tools-guide.md" "$HOME/session-tools-guide.md"

echo "[codex] generated:"
echo "  $CODEX_HOME/AGENTS.md (shared + codex)"
