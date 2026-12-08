#!/bin/bash
# Runs in a throwaway HOME against a stand-in app, so real profiles are never touched.
set -euo pipefail

cli="$(cd "$(dirname "$0")/.." && pwd)/bin/claude-profiles"
tmp=$(cd "$(mktemp -d)" && pwd -P)
lsregister="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
trap '"$lsregister" -u "$tmp/home/Applications/Claude Work.app" 2>/dev/null || true; rm -rf "$tmp"' EXIT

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
"$cli" create work >/dev/null
out=$("$app/Contents/MacOS/Claude" extra)
[[ "$out" == "$HOME/.claude-work --user-data-dir=$HOME/ClaudeProfiles/work extra" ]] || fail "wrapper: $out"
pass "create isolates config and data"

"$cli" create work >/dev/null
[[ -f "$app/Contents/MacOS/Claude.real" ]] || fail "rebuild lost the real binary"
pass "create can rebuild a profile"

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
