#!/bin/bash
# Removes what install.sh added. Your Claude settings and sign-in in ~/.claude
# and ~/.claude.json are kept; delete them yourself if you want a clean slate.
set -euo pipefail

INSTALL_DIR="${CLAUDE_BIGSUR_HOME:-$HOME/.claude-bigsur}"

for f in "$HOME/.zshrc" "$HOME/.bash_profile"; do
  [ -f "$f" ] || continue
  if grep -qF "# >>> claude-bigsur >>>" "$f"; then
    # Delete the marked block (portable sed: BSD on macOS, GNU elsewhere).
    sed '/# >>> claude-bigsur >>>/,/# <<< claude-bigsur <<</d' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
    echo "Removed PATH entry from $f"
  fi
done

if [ -d "$INSTALL_DIR" ]; then
  rm -rf "$INSTALL_DIR"
  echo "Removed $INSTALL_DIR"
fi
echo "Claude Code (Big Sur build) uninstalled. Open a new Terminal window."
