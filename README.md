# claude-profiles

[![CI](https://github.com/M-Hammad-Faisal/claude-profiles/actions/workflows/ci.yml/badge.svg)](https://github.com/M-Hammad-Faisal/claude-profiles/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Run several Claude accounts side by side on one Mac, and back up each account's Claude Code memories.

The Claude desktop app signs in to one account at a time. `claude-profiles` adds a small launcher for each additional account, which starts your installed app with a separate login, configuration and memory. The app is never copied, modified or re-signed, so it keeps updating itself.

> **Unofficial.** Not affiliated with or supported by Anthropic. Read [Limitations](#limitations) before using it, and make sure your use fits Anthropic's terms and your employer's policies.

## Requirements

- macOS
- Claude desktop app
- git

## Install

```bash
git clone https://github.com/M-Hammad-Faisal/claude-profiles.git
cd claude-profiles
make install
```

This copies the script to `~/.local/bin`. Add that folder to your `PATH` if it is not already there, or choose another prefix with `make install PREFIX=/usr/local`.

## Quick start

```bash
claude-profiles create work
```

To sign in, quit every Claude window (Cmd+Q), then run this from Terminal:

```bash
claude-profiles login work
```

The browser returns from sign-in through a `claude://` link, which reaches a running instance. With only one account running, it reaches the right one. Afterwards open **Claude Work** from Spotlight, and your first account with `claude-profiles open original`.

## Commands

| Command | Description |
|---|---|
| `create <name>` | Add a `Claude <Name>` launcher |
| `open <name\|original>` | Open an account |
| `login <name\|original>` | Open an account for sign-in when no other is running |
| `git-identity <name> <user.name> <email>` | Use a different git identity inside a profile |
| `list` | Show profiles |
| `remove <name>` | Delete a launcher. Data and memories are kept |
| `doctor` | Check the setup |
| `sync` | Back up every account's memories |
| `schedule [hour]` | Run `sync` daily (default 09:00) |
| `unschedule` | Stop the daily sync |
| `version` | Print the version |

## How it works

Each launcher runs your installed Claude as a new instance with `CLAUDE_CONFIG_DIR` and `--user-data-dir` set. If that account is already running, it is brought to the front instead.

| What | Where |
|---|---|
| Launcher | `~/Applications/Claude <Name>.app` |
| Login and app data | `~/ClaudeProfiles/<name>` |
| Claude Code config, skills, memory, git identity | `~/.claude-<name>` |

## Memory backup

`sync` copies Markdown memory files from every `~/.claude*` configuration into a git repository, one folder per account:

```
~/claude-memories-backup/
├── default/<project>/memory/*.md
└── work/<project>/memory/*.md
```

It commits locally and pushes only if you add a remote:

```bash
git -C ~/claude-memories-backup remote add origin <your-private-repo-url>
```

> **Use a private repository.** Memories can contain project details, internal names and other sensitive text. Check that you are allowed to store work information there.

Files deleted from an account are not deleted from the backup.

## Configuration

| Variable | Default | Purpose |
|---|---|---|
| `CLAUDE_APP` | `Claude.app` in `/Applications` or `~/Applications` | App to launch |
| `CLAUDE_MEMORY_REPO` | `~/claude-memories-backup` | Backup repository |

## Limitations

- **Running windows are all named "Claude".** The launchers are called `Claude <Name>`, but the Dock, menu bar and app switcher take the name and icon from the one installed app. Renaming it per account would mean copying and re-signing it, which breaks auto-update, so this tool does not. Each launcher's icon carries a coloured badge with the account's initial, but once running, the window shows the plain Claude icon. To tell running windows apart, check the account shown inside each, or give each a different appearance (light or dark) in Claude's settings.
- While a profile is running, the normal Claude icon may just focus it. Use `claude-profiles open original`.
- Sign-in needs the other accounts to be quit.
- Profiles share your files, SSH keys and Keychain. `git-identity` changes the commit author, not access. For real isolation use separate macOS users.
- It relies on Claude honoring `--user-data-dir` and `CLAUDE_CONFIG_DIR`, which an update could change.

## Uninstall

```bash
claude-profiles unschedule
claude-profiles remove work
make uninstall
```

Delete `~/ClaudeProfiles/<name>` and `~/.claude-<name>` yourself if you no longer want that account's data.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
