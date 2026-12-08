# claude-profiles

[![CI](https://github.com/M-Hammad-Faisal/claude-profiles/actions/workflows/ci.yml/badge.svg)](https://github.com/M-Hammad-Faisal/claude-profiles/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Run several Claude accounts side by side on one Mac, and back up each account's Claude Code memories.

The Claude desktop app signs in to one account at a time. `claude-profiles` builds an extra copy of the app for each additional account, each with its own login, configuration and memory. Your original app is never modified.

> **Unofficial.** Not affiliated with or supported by Anthropic. Read [Limitations](#limitations) before using it, and make sure your use fits Anthropic's terms and your employer's policies.

## Requirements

- macOS
- Claude desktop app
- git
- Xcode Command Line Tools, for `login` (`xcode-select --install`)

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
claude-profiles login work
```

Open **Claude Work**, sign in with your second account, then hand sign-in links back to the original app:

```bash
claude-profiles login original
```

The `login` step is needed because the browser returns from sign-in through a `claude://` link, which only one app can receive.

## Commands

| Command | Description |
|---|---|
| `create <name>` | Build `Claude <Name>.app`. Run again to rebuild after a Claude update |
| `list` | Show profiles |
| `login <name>` | Send `claude://` links to a profile (`original` to restore) |
| `remove <name>` | Delete a profile's app. Its data and memories are kept |
| `sync` | Back up every account's memories |
| `schedule [hour]` | Run `sync` daily (default 09:00) |
| `unschedule` | Stop the daily sync |
| `version` | Print the version |

## How it works

For each profile, `create` copies the Claude app, gives the copy its own bundle identifier, wraps its executable to set `CLAUDE_CONFIG_DIR` and `--user-data-dir`, and signs the result locally.

| What | Where |
|---|---|
| App | `~/Applications/Claude <Name>.app` |
| Login and app data | `~/ClaudeProfiles/<name>` |
| Claude Code config, skills, memory | `~/.claude-<name>` |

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
| `CLAUDE_APP` | `Claude.app` in `/Applications` or `~/Applications` | App to copy |
| `CLAUDE_MEMORY_REPO` | `~/claude-memories-backup` | Backup repository |

## Limitations

- Profile apps are signed locally, so they **do not auto-update**. After updating Claude, quit the profile app and run `create <name>` again.
- Local signing drops Anthropic's signature and entitlements. Some system features may not work in profile apps, and macOS may ask for Keychain access again.
- A Claude update could change behavior this tool depends on.
- Profiles share your files, git and SSH credentials. This separates accounts; it is not a security sandbox.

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
