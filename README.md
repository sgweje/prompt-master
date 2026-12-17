# Prompt Master

Type a rough prompt, click **✦ Prompt Master**, and your draft in the prompt box is replaced by a clearer, more specific and more complete prompt: goal, context, constraints, output format and success criteria, keeping every detail you wrote. Review it, then send. **Undo** puts your original draft back. You can also run `/prompt-master`.

## Install

At the prompt of a Claude Code terminal session:

```
/plugin install prompt-master --marketplace sgweje/prompt-master
```

Answer `y` to add the marketplace, then pick a scope.

From a shell:

```
claude plugin install prompt-master --marketplace sgweje/prompt-master
```

## Where the button shows

- A **✦ Prompt Master** row right above the message box (terminal, desktop app, VS Code, mobile).
- A clickable chip beside the message box (desktop app Code tab, terminal fullscreen).
- The `/prompt-master` command.

The rewrite is a separate call to Claude Sonnet; nothing is sent until you press send yourself.

## Running Claude Code on macOS Big Sur

Current Claude Code needs macOS 13 or later. For Intel Macs on Big Sur (11.x), see [bigsur/](bigsur/README.md): a one-command installer for the last version that runs there.

## License

MIT
