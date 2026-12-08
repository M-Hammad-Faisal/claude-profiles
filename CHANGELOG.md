# Changelog

## 0.2.0

- Profiles are now launchers for the installed app instead of re-signed copies, so auto-update and Anthropic's signature are kept.
- Added `open`, `doctor` and `git-identity`. `login` no longer needs Xcode tools.
- Fixed: `login` detects any running Claude; `sync` merges a newer remote; `schedule` escapes paths; `doctor` detects a moved sync script; `git-identity` keeps XDG git settings.
- Upgrading from 0.1.0: quit the profile app and run `create <name>` again.

## 0.1.0

- Initial release: profile apps (`create`, `list`, `remove`), sign-in link switching (`login`), memory backup (`sync`, `schedule`, `unschedule`).
