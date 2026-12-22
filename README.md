# claude-profiles

[![CI](https://github.com/M-Hammad-Faisal/claude-profiles/actions/workflows/ci.yml/badge.svg)](https://github.com/M-Hammad-Faisal/claude-profiles/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Run several Claude accounts side by side on one Mac, from a small app or the command line.

The Claude desktop app signs in to one account at a time. `claude-profiles` adds a small launcher for each additional account, which starts your installed app with a separate login, configuration and memory. The app is never copied, modified or re-signed, so it keeps updating itself.

> **Unofficial.** Not affiliated with or supported by Anthropic. Read [Limitations](#limitations) before using it, and make sure your use fits Anthropic's terms and your employer's policies.

## Requirements

- macOS 13 or later
- Claude desktop app
- git (only for `git-identity`)

## Install

**The app (recommended).** Download `Claude-Profiles-<version>.zip` from the [latest release](https://github.com/M-Hammad-Faisal/claude-profiles/releases/latest), unzip it and drag **Claude Profiles** to Applications. It is signed only ad hoc, so macOS asks you to confirm it the first time: right-click the app, choose Open, then Open again. From its window you can add accounts, open them, sign in, set a git identity per account and turn link routing on or off. Every click runs the command-line tool described below.

**Build it yourself.** You need Xcode's command line tools (`xcode-select --install`):

```bash
git clone https://github.com/M-Hammad-Faisal/claude-profiles.git
cd claude-profiles
make app        # builds build/Claude Profiles.app
make dist       # also zips it
```

**Command line only:**

```bash
make install    # copies the script to ~/.local/bin
```

Add `~/.local/bin` to your `PATH` if it is not already there, or choose another prefix with `make install PREFIX=/usr/local`. Every push to `main` also builds the app in CI (see the workflow's artifacts), and a version tag such as `v0.6.0` publishes a release.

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
| `remove <name>` | Delete a launcher. Its login, settings and memories are kept on disk |
| `doctor [--confirm]` | Check the setup, and that a Claude update did not break account separation |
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

## Configuration

| Variable | Default | Purpose |
|---|---|---|
| `CLAUDE_APP` | `Claude.app` in `/Applications` or `~/Applications` | App to launch |

## Limitations

These come from how macOS and the Claude app work, so this tool cannot remove them without re-signing Claude, which would break its signature and auto-update.

- **Running windows are all named "Claude".** The launchers are called `Claude <Name>`, and each launcher icon carries a coloured badge with the account's initial. Once running, the Dock, menu bar and app switcher take the name and icon from the one installed app. To tell running windows apart, check the account shown inside each, or give each a different appearance (light or dark) in Claude's settings.
- **Notification clicks can open either account.** macOS ties notifications to the app's bundle ID, which all accounts share, so it chooses which running instance receives the click. The notification text names the account. Turning off notifications in one account avoids the mix-up.
- **`claude://` links go to whichever account macOS picks**, unless you turn on `link-routing`. Then a link opens in the account in front, and asks when it can't tell (for example a link from a browser while several accounts are open). Sign-in links always go to the account you are signing in to, and while `login` runs, do not open other `claude://` links.
- **Accounts share the rest of your Mac.** Files, SSH keys, the Keychain and system settings are shared. `git-identity` changes the commit author, not access. For real isolation use separate macOS users.
- **The `claude` command-line tool uses one config folder.** By default it uses `~/.claude`. To use another account's, set `CLAUDE_CONFIG_DIR=~/.claude-<name>` in that terminal.
- **It relies on Claude honoring `--user-data-dir` and `CLAUDE_CONFIG_DIR`.** An update could change that. After each update `doctor` checks that running accounts are still separate and warns if not.
- **macOS may ask once** whether the sign-in helper can control Claude. Allow it, or sign-in links cannot be passed on.

## Uninstall

```bash
claude-profiles link-routing off
claude-profiles remove work     # once per account
make uninstall                  # if you installed the command
```

Then delete the Claude Profiles app. Delete `~/ClaudeProfiles/<name>` and `~/.claude-<name>` yourself if you no longer want that account's data.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
