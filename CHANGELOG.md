# Changelog

## 0.6.0

- Removed: the memory backup (`sync`, `schedule`, `unschedule`, `CLAUDE_MEMORY_REPO`) and its section in the app. It was a personal add-on and is not part of managing accounts. If you used `schedule`, run `launchctl unload ~/Library/LaunchAgents/com.claudeprofiles.sync.plist` and delete that file.
- Added: an app icon.
- Added: CI builds the app on every push and keeps the zip as an artifact; pushing a `v*` tag publishes a GitHub release with the app.
- Updated: GitHub Actions to `actions/checkout@v7` and `actions/upload-artifact@v7`.

## 0.5.0

- Added: the Claude Profiles app (`make app`), a window for adding, opening and signing in accounts, git identity, link routing and memory backup.
- Added: `link-routing on|off|status`. `claude://` links open in the account in front, or ask which account when it is unclear. Added `status`.

## 0.4.0

- Added: `login` no longer needs other accounts to be quit. A small helper app receives the `claude://` sign-in link and passes it to the account being signed in, then links go back to Claude. Added `reset-links` and a log at `~/Library/Logs/claude-profiles.log`.
- Added: `doctor` remembers the Claude version it checked and, after an update, verifies that running accounts still use their own folders (`doctor --confirm` records the current version).
- Fixed: an account whose data folder is Claude's default folder was opened a second time when running without flags. Run `create <name>` again to update existing launchers.

## 0.3.0

- Added: each launcher icon gets a coloured badge with the account's first letter, so launchers are easy to tell apart in Finder, the Dock (when pinned) and Spotlight. Run `create <name>` again to update existing launchers.

## 0.2.1

- Fixed: opening an account that is already running started a second copy on the same data folder. It is now brought to the front. Run `create <name>` again to update existing launchers.

## 0.2.0

- Profiles are now launchers for the installed app instead of re-signed copies, so auto-update and Anthropic's signature are kept.
- Added `open`, `doctor` and `git-identity`. `login` no longer needs Xcode tools.
- Fixed: `login` detects any running Claude; `sync` merges a newer remote; `schedule` escapes paths; `doctor` detects a moved sync script; `git-identity` keeps XDG git settings.
- Upgrading from 0.1.0: quit the profile app and run `create <name>` again.

## 0.1.0

- Initial release: profile apps (`create`, `list`, `remove`), sign-in link switching (`login`), memory backup (`sync`, `schedule`, `unschedule`).
