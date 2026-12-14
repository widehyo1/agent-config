#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
GEMINI_CONFIG="${GEMINI_CONFIG:-$HOME/.gemini/config}"

mkdir -p "$GEMINI_CONFIG"

ln -sfn "$REPO_ROOT/shared/personal-tools.md" "$GEMINI_CONFIG/personal-tools.md"
ln -sfn "$REPO_ROOT/shared/local-tools-source-map.md" "$GEMINI_CONFIG/local-tools-source-map.md"
ln -sfn "$REPO_ROOT/shared/session-tools-guide.md" "$HOME/session-tools-guide.md"
ln -sfn "$SCRIPT_DIR/hooks.json" "$GEMINI_CONFIG/hooks.json"
ln -sfn "$SCRIPT_DIR/hooks" "$GEMINI_CONFIG/hooks"

{
  cat "$REPO_ROOT/shared/AGENTS.md"
  printf '\n---\n\n'
  cat "$SCRIPT_DIR/AGENTS.md"
} > "$GEMINI_CONFIG/AGENTS.md"

echo "[agy] installed:"
echo "  $GEMINI_CONFIG/AGENTS.md (shared + agy)"
echo "  $GEMINI_CONFIG/hooks.json -> $SCRIPT_DIR/hooks.json"
echo "  $GEMINI_CONFIG/hooks -> $SCRIPT_DIR/hooks"
echo "  $GEMINI_CONFIG/personal-tools.md -> $REPO_ROOT/shared/personal-tools.md"
echo "  $GEMINI_CONFIG/local-tools-source-map.md -> $REPO_ROOT/shared/local-tools-source-map.md"
