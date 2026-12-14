#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
CLAUDE_HOME="${CLAUDE_HOME:-$HOME/.claude}"

mkdir -p "$CLAUDE_HOME"

ln -sfn "$SCRIPT_DIR/AGENTS.md" "$CLAUDE_HOME/CLAUDE.md"
ln -sfn "$REPO_ROOT/shared/AGENTS.md" "$CLAUDE_HOME/AGENTS.shared.md"
ln -sfn "$REPO_ROOT/shared/session-tools-guide.md" "$HOME/session-tools-guide.md"

echo "[claude] linked:"
echo "  $CLAUDE_HOME/CLAUDE.md -> $SCRIPT_DIR/AGENTS.md"
echo "  $CLAUDE_HOME/AGENTS.shared.md -> $REPO_ROOT/shared/AGENTS.md"
