# Contributing

Issues and pull requests are welcome.

1. Fork and create a branch.
2. Make a focused change and add a test in `tests/run.sh` when behavior changes.
3. Run `make lint test` (needs [ShellCheck](https://www.shellcheck.net/)).
4. Open a pull request describing what changed and how you checked it.

Keep the script compatible with the Bash 3.2 that ships with macOS. Tests must not touch the real `HOME`.
