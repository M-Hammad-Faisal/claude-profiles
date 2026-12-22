# Contributing

Issues and pull requests are welcome.

1. Fork and create a branch.
2. Make a focused change and add a test in `tests/run.sh` when behavior changes.
3. Run `make lint test` (needs [ShellCheck](https://www.shellcheck.net/)).
4. Open a pull request describing what changed and how you checked it.

Keep the script compatible with the Bash 3.2 that ships with macOS. Tests must not touch the real `HOME`.

The app lives in `app/` (SwiftUI, no dependencies beyond Xcode's command line tools). It only calls the command-line tool, so put behavior in `bin/claude-profiles`, not in the app. `make app` builds it, and `./app/make-icon.sh` regenerates the icon.

Releases: update `VERSION` in `bin/claude-profiles` and `CHANGELOG.md`, then push a tag such as `v0.6.0`. The release workflow checks the tag matches `VERSION`, tests, builds the app and publishes the zip.
