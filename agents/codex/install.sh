#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
STATE_DIR="${AGENT_CONFIG_HOME:-$HOME/.agent-config}"

mkdir -p "$CODEX_HOME" "$STATE_DIR/shared"

render_shared() {
  local name="$1"
  python3 -c 'import os, pathlib, sys; p = pathlib.Path(sys.argv[1]); d = pathlib.Path(sys.argv[2]); d.write_text(p.read_text(encoding="utf-8").replace("__HOME__", os.environ["HOME"]).replace("__AGENT_CONFIG_HOME__", sys.argv[3]), encoding="utf-8")' \
    "$REPO_ROOT/shared/$name" "$STATE_DIR/shared/$name" "$STATE_DIR"
}

render_shared "AGENTS.md"
render_shared "personal-tools.md"
render_shared "local-tools-source-map.md"
render_shared "session-tools-guide.md"

{
  cat "$STATE_DIR/shared/AGENTS.md"
  printf '\n---\n\n'
  cat "$SCRIPT_DIR/AGENTS.md"
} > "$CODEX_HOME/AGENTS.md"

ln -sfn "$STATE_DIR/shared/session-tools-guide.md" "$HOME/session-tools-guide.md"

echo "[codex] generated:"
echo "  $CODEX_HOME/AGENTS.md (shared + codex)"
