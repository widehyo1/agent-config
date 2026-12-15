#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
GEMINI_CONFIG="${GEMINI_CONFIG:-$HOME/.gemini/config}"
AGY_CLI_HOME="${AGY_CLI_HOME:-$HOME/.gemini/antigravity-cli}"
AGY_CONFIG="${AGY_CONFIG:-$HOME/.config/agy}"
STATE_DIR="${AGENT_CONFIG_HOME:-$HOME/.agent-config}"
FORCE_SETTINGS="${FORCE_SETTINGS:-0}"

mkdir -p "$GEMINI_CONFIG" "$AGY_CLI_HOME" "$AGY_CONFIG" "$STATE_DIR/shared"

render_file() {
  local src="$1" dst="$2"
  python3 -c 'import os, pathlib, sys; p = pathlib.Path(sys.argv[1]); d = pathlib.Path(sys.argv[2]); d.write_text(p.read_text(encoding="utf-8").replace("__HOME__", os.environ["HOME"]).replace("__AGENT_CONFIG_HOME__", sys.argv[3]), encoding="utf-8")' \
    "$src" "$dst" "$STATE_DIR"
}

for doc in AGENTS.md personal-tools.md local-tools-source-map.md session-tools-guide.md; do
  render_file "$REPO_ROOT/shared/$doc" "$STATE_DIR/shared/$doc"
done

ln -sfn "$STATE_DIR/shared/personal-tools.md" "$GEMINI_CONFIG/personal-tools.md"
ln -sfn "$STATE_DIR/shared/local-tools-source-map.md" "$GEMINI_CONFIG/local-tools-source-map.md"
ln -sfn "$STATE_DIR/shared/session-tools-guide.md" "$HOME/session-tools-guide.md"
ln -sfn "$SCRIPT_DIR/hooks.json" "$GEMINI_CONFIG/hooks.json"
ln -sfn "$SCRIPT_DIR/hooks" "$GEMINI_CONFIG/hooks"
ln -sfn "$SCRIPT_DIR/statusline.py" "$AGY_CONFIG/statusline.py"

{
  cat "$STATE_DIR/shared/AGENTS.md"
  printf '\n---\n\n'
  cat "$SCRIPT_DIR/AGENTS.md"
} > "$GEMINI_CONFIG/AGENTS.md"

if [[ "$FORCE_SETTINGS" -eq 1 || ! -f "$AGY_CLI_HOME/settings.json" ]]; then
  render_file "$SCRIPT_DIR/settings.template.json" "$AGY_CLI_HOME/settings.json"
  echo "  $AGY_CLI_HOME/settings.json (rendered from template)"
else
  echo "  $AGY_CLI_HOME/settings.json (kept existing; use FORCE_SETTINGS=1 to overwrite)"
fi

echo "[agy] installed:"
echo "  $GEMINI_CONFIG/AGENTS.md (shared + agy)"
echo "  $GEMINI_CONFIG/hooks.json -> $SCRIPT_DIR/hooks.json"
echo "  $GEMINI_CONFIG/hooks -> $SCRIPT_DIR/hooks"
echo "  $AGY_CONFIG/statusline.py -> $SCRIPT_DIR/statusline.py"
echo "  $GEMINI_CONFIG/personal-tools.md -> $STATE_DIR/shared/personal-tools.md"
echo "  $GEMINI_CONFIG/local-tools-source-map.md -> $STATE_DIR/shared/local-tools-source-map.md"
