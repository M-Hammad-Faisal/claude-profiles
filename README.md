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

## The app

If you prefer not to use Terminal, build the Claude Profiles app. It adds accounts, opens them, signs in, sets a git identity, turns link routing on or off, and runs or schedules the memory backup, all from one window.

```bash
make app
open "build/Claude Profiles.app"
```

Drag it to `/Applications` if you like. It needs Xcode's command line tools to build (`xcode-select --install`). The app is signed only on your Mac (ad-hoc), so if you download a copy built by someone else, macOS asks you to confirm it the first time: right-click it, choose Open, then Open again. The app runs the same `claude-profiles` tool underneath, so everything below also works in Terminal.

## Quick start

```bash
claude-profiles create work
```

To sign in, run this from Terminal. Your other accounts can stay open:

```bash
claude-profiles login work
```

The browser returns from sign-in through a `claude://` link. While you sign in, a small helper app takes over those links and hands the link to the account you are signing in. When the link arrives (or after ten minutes), links go back to the Claude app. The first time, macOS may ask whether the helper may control Claude: allow it. Afterwards open **Claude Work** from Spotlight, and your first account with `claude-profiles open original`.

## Commands

| Command | Description |
|---|---|
| `create <name>` | Add a `Claude <Name>` launcher |
| `open <name\|original>` | Open an account |
| `login <name\|original>` | Sign in to an account while others stay open |
| `link-routing on\|off\|status` | Open `claude://` links in the account in front, or ask which one |
| `status` | List accounts and whether each is running |
| `reset-links` | Point `claude://` links back at the Claude app, if a sign-in was interrupted |
| `git-identity <name> <user.name> <email>` | Use a different git identity inside a profile |
| `list` | Show profiles |
| `remove <name>` | Delete a launcher. Data and memories are kept |
| `doctor [--confirm]` | Check the setup, and that a Claude update did not break account separation |
| `sync` | Back up every account's memories |
| `schedule [hour]` | Run `sync` daily (default 09:00) |
| `unschedule` | Stop the daily sync |
| `version` | Print the version |

## After Claude updates

This tool relies on two settings the app honors today: `--user-data-dir` and `CLAUDE_CONFIG_DIR`. `doctor` remembers the last Claude version it checked. After an update it checks every running account (its environment and that it writes to its own folder) and tells you if separation looks broken. If no account is running, it asks you to open them and run `doctor` again.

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

These come from how macOS and the Claude app work, so this tool cannot remove them without re-signing Claude, which would break its signature and auto-update.

- **Running windows are all named "Claude".** The launchers are called `Claude <Name>`, and each launcher icon carries a coloured badge with the account's initial. Once running, the Dock, menu bar and app switcher take the name and icon from the one installed app. To tell running windows apart, check the account shown inside each, or give each a different appearance (light or dark) in Claude's settings.
- **Notification clicks can open either account.** macOS ties notifications to the app's bundle ID, which all accounts share, so it chooses which running instance receives the click. The notification text names the account. Turning off notifications in one account avoids the mix-up.
- **`claude://` links go to whichever account macOS picks**, unless you turn on `link-routing`. Then a link opens in the account in front, and asks when it can't tell (for example a link from a browser while several accounts are open). Sign-in links always go to the account you are signing in to, and while `login` runs, do not open other `claude://` links.
- **Accounts share the rest of your Mac.** Files, SSH keys, the Keychain and system settings are shared. `git-identity` changes the commit author, not access. For real isolation use separate macOS users.
- **The `claude` command-line tool uses one config folder.** By default it uses `~/.claude`. To use another account's, set `CLAUDE_CONFIG_DIR=~/.claude-<name>` in that terminal.
- **Backups include everything you sync.** Memories can hold work information. Back up only accounts whose content you may store in that repository.
- **It relies on Claude honoring `--user-data-dir` and `CLAUDE_CONFIG_DIR`.** An update could change that. After each update `doctor` checks that running accounts are still separate and warns if not.
- **macOS may ask once** whether the sign-in helper can control Claude. Allow it, or sign-in links cannot be passed on.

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
