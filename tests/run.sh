#!/bin/bash
# Runs in a throwaway HOME against a stand-in app, so real profiles are never touched.
set -euo pipefail

cli="$(cd "$(dirname "$0")/.." && pwd)/bin/claude-profiles"
tmp=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$tmp"' EXIT

export HOME="$tmp/home" CLAUDE_APP="$tmp/Claude.app"
unset CLAUDE_MEMORY_REPO
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.test
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.test

fail() { echo "FAIL: $*" >&2; exit 1; }
pass() { echo "ok - $*"; }

mkdir -p "$CLAUDE_APP/Contents/MacOS"
printf '#!/bin/sh\necho "$CLAUDE_CONFIG_DIR $*"\n' > "$CLAUDE_APP/Contents/MacOS/Claude"
chmod +x "$CLAUDE_APP/Contents/MacOS/Claude"
cat > "$CLAUDE_APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>test.claude</string>
<key>CFBundleName</key><string>Claude</string>
<key>CFBundleExecutable</key><string>Claude</string>
</dict></plist>
PLIST

app="$HOME/Applications/Claude Work.app"
export CLAUDE_OPEN="$tmp/open"
printf '#!/bin/sh\necho "$*"\n' > "$CLAUDE_OPEN"
chmod +x "$CLAUDE_OPEN"
before=$(find "$CLAUDE_APP" -type f -exec shasum {} +)
"$cli" create work >/dev/null
out=$("$app/Contents/MacOS/launch")
[[ "$out" == "-n -a $CLAUDE_APP --env CLAUDE_CONFIG_DIR=$HOME/.claude-work --args --user-data-dir=$HOME/ClaudeProfiles/work" ]] || fail "launcher: $out"
[[ "$before" == "$(find "$CLAUDE_APP" -type f -exec shasum {} +)" ]] || fail "source app was modified"
pass "create adds a launcher and leaves the app untouched"

"$cli" create work >/dev/null
[[ "$("$cli" open work)" == "$out" ]] || fail "open"
[[ "$("$cli" open original)" == "-n -a $CLAUDE_APP" ]] || fail "open original"
pass "accounts can be opened"

"$cli" git-identity work "Work Person" work@example.test >/dev/null
[[ "$(git config --file "$HOME/.claude-work/gitconfig" user.email)" == "work@example.test" ]] || fail "git identity"
[[ "$("$cli" open work)" == *"GIT_CONFIG_GLOBAL=$HOME/.claude-work/gitconfig"* ]] || fail "git identity not passed"
pass "profiles can have their own git identity"

! "$cli" create 'Bad Name' 2>/dev/null || fail "accepted a bad name"
! "$cli" create original 2>/dev/null || fail "accepted a reserved name"
pass "names are validated"

mkdir -p "$HOME/.claude-work/projects/-demo/memory"
echo note > "$HOME/.claude-work/projects/-demo/memory/MEMORY.md"
ln -s "$HOME/.claude-work" "$HOME/.claude"
"$cli" sync >/dev/null
repo="$HOME/claude-memories-backup"
[[ -f "$repo/work/-demo/memory/MEMORY.md" ]] || fail "memory not backed up"
[[ ! -e "$repo/default" ]] || fail "symlinked config copied twice"
[[ "$("$cli" sync)" == *"No changes."* ]] || fail "second sync should be a no-op"
pass "sync backs up each account once"

"$cli" remove work >/dev/null
[[ ! -d "$app" && -d "$HOME/ClaudeProfiles/work" && -d "$HOME/.claude-work" ]] || fail "remove"
pass "remove keeps data"
