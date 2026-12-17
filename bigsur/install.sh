#!/bin/bash
# Claude Code for macOS Big Sur (11.x), Intel Macs.
#
# Current Claude Code releases ship a native binary that needs macOS 13 or later,
# so they will not start on Big Sur. This script installs the last release that
# still runs on Node.js (2.1.112), together with a private copy of Node.js 22
# (the newest Node line that supports macOS 11). Nothing is installed system-wide
# and no admin password is needed: everything goes into ~/.claude-bigsur.
#
# Usage:   bash install.sh
# Remove:  bash uninstall.sh

set -euo pipefail

CLAUDE_VERSION="2.1.112"
NODE_VERSION="v22.24.0"
INSTALL_DIR="${CLAUDE_BIGSUR_HOME:-$HOME/.claude-bigsur}"

# Platform of the Node.js download. Only darwin-x64 is meant for real use; the
# override exists so the script can be tested on another machine.
NODE_PLATFORM="${CLAUDE_BIGSUR_NODE_PLATFORM:-darwin-x64}"

say()  { printf '\033[1m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[33mWarning:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[31mError:\033[0m %s\n' "$*" >&2; exit 1; }

# ---------------------------------------------------------------- checks
if [ -z "${CLAUDE_BIGSUR_NODE_PLATFORM:-}" ]; then
  [ "$(uname -s)" = "Darwin" ] || die "This installer is for macOS."
  if [ "$(uname -m)" != "x86_64" ]; then
    warn "This Mac is not Intel ($(uname -m)). It will run under Rosetta if available."
  fi
  macos="$(sw_vers -productVersion)"
  major="${macos%%.*}"
  if [ "$major" -ge 13 ] 2>/dev/null; then
    warn "macOS $macos can run the official installer, which gets updates:"
    warn "  curl -fsSL https://claude.ai/install.sh | bash"
    printf 'Continue with this older version anyway? [y/N] '
    read -r answer
    case "$answer" in y|Y|yes|YES) ;; *) exit 0 ;; esac
  elif [ "$major" -lt 11 ] 2>/dev/null; then
    die "macOS $macos is too old: Node.js 22 needs macOS 11 (Big Sur) or later."
  fi
  say "macOS $macos detected."
fi

command -v curl >/dev/null || die "curl is missing."
command -v tar  >/dev/null || die "tar is missing."

sha256() {
  if command -v shasum >/dev/null; then shasum -a 256 "$1" | awk '{print $1}'
  else sha256sum "$1" | awk '{print $1}'; fi
}

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# ---------------------------------------------------------------- Node.js
node_name="node-$NODE_VERSION-$NODE_PLATFORM"
node_dir="$INSTALL_DIR/node"

if [ -x "$node_dir/bin/node" ] && [ "$("$node_dir/bin/node" --version 2>/dev/null)" = "$NODE_VERSION" ]; then
  say "Node.js $NODE_VERSION already installed."
else
  say "Downloading Node.js $NODE_VERSION..."
  base="https://nodejs.org/dist/$NODE_VERSION"
  curl -fL --progress-bar "$base/$node_name.tar.gz" -o "$tmp/node.tar.gz"
  curl -fsSL "$base/SHASUMS256.txt" -o "$tmp/SHASUMS256.txt"
  expected="$(awk -v f="$node_name.tar.gz" '$2==f {print $1}' "$tmp/SHASUMS256.txt")"
  [ -n "$expected" ] || die "No checksum published for $node_name.tar.gz."
  [ "$(sha256 "$tmp/node.tar.gz")" = "$expected" ] || die "Node.js download failed its checksum; try again."
  say "Checksum OK. Unpacking..."
  mkdir -p "$INSTALL_DIR"
  rm -rf "$node_dir"
  tar -xzf "$tmp/node.tar.gz" -C "$tmp"
  mv "$tmp/$node_name" "$node_dir"
fi

NODE="$node_dir/bin/node"
NPM="$node_dir/bin/npm"
"$NODE" --version >/dev/null || die "Node.js does not start on this Mac."

# ---------------------------------------------------------------- Claude Code
app_dir="$INSTALL_DIR/app"
cli="$app_dir/node_modules/@anthropic-ai/claude-code/cli.js"

say "Installing Claude Code $CLAUDE_VERSION..."
mkdir -p "$app_dir"
# Use our own Node and a private prefix so nothing touches a system npm.
PATH="$node_dir/bin:$PATH" "$NPM" install \
  --prefix "$app_dir" \
  --no-fund --no-audit --no-update-notifier --loglevel=error \
  "@anthropic-ai/claude-code@$CLAUDE_VERSION"
[ -f "$cli" ] || die "Claude Code did not install (cli.js missing)."

# ---------------------------------------------------------------- launcher
bin_dir="$INSTALL_DIR/bin"
mkdir -p "$bin_dir"
cat > "$bin_dir/claude" <<EOF
#!/bin/bash
# Launcher for Claude Code $CLAUDE_VERSION on macOS Big Sur (made by install.sh).

# Newer versions do not run on Big Sur, so never update in place.
export DISABLE_AUTOUPDATER=1
# Skips the remote "please update" check (and telemetry), which would otherwise
# refuse to start this pinned version once it is considered too old.
export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1

case "\${1:-}" in
  update|upgrade|install)
    echo "Claude Code is pinned to $CLAUDE_VERSION: newer releases need macOS 13 or later."
    echo "Updating would leave you with a 'claude' that does not start on this Mac."
    exit 1 ;;
esac

exec "$NODE" "$cli" "\$@"
EOF
chmod +x "$bin_dir/claude"

# ---------------------------------------------------------------- PATH
marker_start="# >>> claude-bigsur >>>"
marker_end="# <<< claude-bigsur <<<"
block="$marker_start
export PATH=\"$bin_dir:\$PATH\"
$marker_end"

add_to_profile() {
  local f="$1"
  [ -f "$f" ] || touch "$f"
  if grep -qF "$marker_start" "$f"; then return; fi
  printf '\n%s\n' "$block" >> "$f"
  say "Added Claude Code to PATH in $f"
}
add_to_profile "$HOME/.zshrc"          # Big Sur's default shell
add_to_profile "$HOME/.bash_profile"   # in case you use bash

# ---------------------------------------------------------------- done
version="$("$bin_dir/claude" --version 2>&1 || true)"
case "$version" in
  *"$CLAUDE_VERSION"*) ;;
  *) die "Installed, but 'claude --version' failed: $version" ;;
esac

other="$(PATH="$(printf '%s' "$PATH" | tr ':' '\n' | grep -vxF "$bin_dir" | paste -sd: -)" command -v claude 2>/dev/null || true)"

echo
say "Done: $version"
echo
echo "  1. Open a new Terminal window (or run:  source ~/.zshrc)"
echo "  2. cd into a project folder"
echo "  3. Run:  claude"
echo
echo "  The first run opens your browser to sign in with your Claude account,"
echo "  or you can use an Anthropic API key (export ANTHROPIC_API_KEY=...)."
if [ -n "$other" ]; then
  echo
  warn "Another 'claude' is also installed at $other."
  warn "If it is a newer version it will not start on Big Sur; remove it, or make sure"
  warn "$bin_dir comes first in PATH (it does after the profile line above)."
fi
