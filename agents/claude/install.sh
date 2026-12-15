#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
CLAUDE_HOME="${CLAUDE_HOME:-$HOME/.claude}"
STATE_DIR="${AGENT_CONFIG_HOME:-$HOME/.agent-config}"

mkdir -p "$CLAUDE_HOME" "$STATE_DIR/shared"

render_shared() {
  local name="$1"
  python3 -c 'import os, pathlib, sys; p = pathlib.Path(sys.argv[1]); d = pathlib.Path(sys.argv[2]); d.write_text(p.read_text(encoding="utf-8").replace("__HOME__", os.environ["HOME"]).replace("__AGENT_CONFIG_HOME__", sys.argv[3]), encoding="utf-8")' \
    "$REPO_ROOT/shared/$name" "$STATE_DIR/shared/$name" "$STATE_DIR"
}

render_shared "AGENTS.md"
render_shared "personal-tools.md"
render_shared "local-tools-source-map.md"
render_shared "session-tools-guide.md"

ln -sfn "$SCRIPT_DIR/AGENTS.md" "$CLAUDE_HOME/CLAUDE.md"
ln -sfn "$STATE_DIR/shared/AGENTS.md" "$CLAUDE_HOME/AGENTS.shared.md"
ln -sfn "$STATE_DIR/shared/session-tools-guide.md" "$HOME/session-tools-guide.md"

echo "[claude] linked:"
echo "  $CLAUDE_HOME/CLAUDE.md -> $SCRIPT_DIR/AGENTS.md"
echo "  $CLAUDE_HOME/AGENTS.shared.md -> $STATE_DIR/shared/AGENTS.md"
