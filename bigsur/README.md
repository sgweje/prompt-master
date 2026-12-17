# Claude Code on macOS Big Sur

For Intel Macs on **macOS 11 (Big Sur)**, such as a 2013–2015 MacBook Pro.

## Why this is needed

The official installer (`curl -fsSL https://claude.ai/install.sh | bash`), Homebrew and current npm releases all install a native `claude` binary built for **macOS 13 or later**. On Big Sur it will not start.

This installer uses the newest release that still works on Big Sur:

| Part | Version | Why this one |
|---|---|---|
| Claude Code | **2.1.112** (April 2026) | The last release that runs as JavaScript on Node.js. From 2.1.113 on it is a native binary that needs macOS 13. |
| Node.js | **22 LTS** (v22.24.0) | The newest Node.js line that supports macOS 11. Node 24 needs macOS 13.5. |

Everything goes into `~/.claude-bigsur`. No admin password, no Homebrew, and your system is left alone.

## Install

In Terminal:

```bash
git clone https://github.com/sgweje/prompt-master.git
```

```bash
bash prompt-master/bigsur/install.sh
```

Then open a **new** Terminal window, `cd` into a project folder, and run:

```bash
claude
```

The first run opens your browser so you can sign in with your Claude account (Pro or Max), or you can use an API key from console.anthropic.com by running `export ANTHROPIC_API_KEY=...` first.

The installer downloads under 100 MB. It checks the Node.js download against nodejs.org's published checksum. Running it again is safe and repairs a broken install.

## What it sets

The `claude` launcher in `~/.claude-bigsur/bin` sets two things on every run:

- `DISABLE_AUTOUPDATER=1`: an automatic update would replace it with a version that does not start on Big Sur.
- `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1`: this version asks Anthropic's servers for a minimum version and refuses to start if it is "too old". This setting skips that check. It also turns off usage telemetry and error reporting.

`claude update` and `claude install` are blocked for the same reason.

## Limits

- **No new features or fixes.** You get Claude Code as of April 2026. Most things work: editing files, running commands, git, MCP servers, plugins, `/model`, CLAUDE.md.
- **Newer models may not be listed.** If a model has been released since April 2026, pick it by its ID, for example `claude --model <model-id>`, or with `/model`. If the default model has been retired and you see a "model not found" error, choose a current one the same way.
- **Anthropic could stop accepting this version.** Nothing in this installer can prevent that. If it happens, the options are upgrading macOS (the 2013 MacBook Pro officially stops at Big Sur; OpenCore Legacy Patcher can install newer macOS on it, unofficially) or running Claude Code on another machine or in the cloud at claude.ai/code.
- **4 GB of RAM** is the documented minimum. Close other heavy apps (browsers especially) during long sessions.

## Uninstall

```bash
bash prompt-master/bigsur/uninstall.sh
```

This removes `~/.claude-bigsur` and the PATH lines it added to `~/.zshrc` and `~/.bash_profile`. Your sign-in and settings in `~/.claude` and `~/.claude.json` are kept.

## Troubleshooting

- **`claude: command not found`**: open a new Terminal window, or run `source ~/.zshrc`.
- **A different `claude` runs** (check with `which claude`): an earlier install from npm, Homebrew or the official installer is first in your PATH. Remove it (`npm uninstall -g @anthropic-ai/claude-code`, `brew uninstall --cask claude-code`, or `rm ~/.local/bin/claude`) and open a new window.
- **"Bad CPU type" or the Node download fails**: this installer is for Intel Macs on macOS 11 or later.
