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

# Sign-in: the helper owns claude:// links only while signing in, then hands the link to that account.
cat > "$tmp/links" <<'SH'
#!/bin/sh
echo "$*" >> "$LINKS_LOG"
SH
chmod +x "$tmp/links"
export CLAUDE_LINKS="$tmp/links" LINKS_LOG="$tmp/links.log"
: > "$LINKS_LOG"
printf '#!/bin/sh\necho "  42 %s/Contents/MacOS/Claude --user-data-dir=%s/ClaudeProfiles/work"\n' "$CLAUDE_APP" "$HOME" > "$tmp/ps"
chmod +x "$tmp/ps"
export CLAUDE_FOCUS="$tmp/focus"
printf '#!/bin/sh\necho "focused $1"\n' > "$CLAUDE_FOCUS"
chmod +x "$CLAUDE_FOCUS"
"$cli" create work >/dev/null
CLAUDE_PS="$tmp/ps" CLAUDE_LOGIN_WAIT=20 "$cli" login work > "$tmp/login.out" &
login_pid=$!
for _ in $(seq 1 50); do grep -q "set com.claudeprofiles.router" "$LINKS_LOG" && break; sleep 0.1; done
grep -q "set com.claudeprofiles.router" "$LINKS_LOG" || fail "links not handed to the helper"
sleep 0.5
CLAUDE_PS="$tmp/ps" "$cli" route "claude://auth?code=1" >/dev/null
wait "$login_pid" || fail "login did not finish after the link arrived"
grep -q "forward 42 claude://auth?code=1" "$LINKS_LOG" || fail "link not sent to the right account"
[[ "$(grep -c '^set test.claude' "$LINKS_LOG")" -ge 1 ]] || fail "links not restored"
[[ ! -f "$HOME/ClaudeProfiles/.login" ]] || fail "login state left behind"
pass "sign-in links go to the account being signed in, then links are restored"

: > "$LINKS_LOG"
printf '%s\n' "work $(( $(date +%s) - 5000 ))" > "$HOME/ClaudeProfiles/.login"
CLAUDE_PS="$tmp/ps" "$cli" route "claude://old" >/dev/null
! grep -q forward "$LINKS_LOG" || fail "forwarded a stale sign-in"
pass "a stale sign-in request is ignored"

git init -q --bare "$tmp/remote.git"
git -C "$repo" remote add origin "$tmp/remote.git"
"$cli" sync >/dev/null
branch=$(git -C "$repo" symbolic-ref --short HEAD)
git clone -q -b "$branch" "$tmp/remote.git" "$tmp/other"
echo other > "$tmp/other/other.md"
git -C "$tmp/other" add -A
git -C "$tmp/other" commit -qm other
git -C "$tmp/other" push -q
echo more > "$HOME/.claude-work/projects/-demo/memory/more.md"
"$cli" sync >/dev/null || fail "sync failed when the remote was ahead"
[[ -f "$repo/other.md" ]] || fail "remote changes not merged"
pass "sync merges a newer remote before pushing"

export CLAUDE_LAUNCHCTL=true
mkdir -p "$tmp/a & b"
cp "$cli" "$tmp/a & b/claude-profiles"
"$tmp/a & b/claude-profiles" schedule 7 >/dev/null
plutil -lint "$HOME/Library/LaunchAgents/com.claudeprofiles.sync.plist" >/dev/null || fail "invalid plist"
rm "$tmp/a & b/claude-profiles"
[[ "$("$cli" doctor || true)" == *"script missing"* ]] || fail "doctor missed a moved script"
pass "schedule escapes paths and doctor finds a moved script"

unset CLAUDE_LAUNCHCTL
export CLAUDE_FOCUS="$tmp/focus"
printf '#!/bin/sh\necho "focused $1"\n' > "$CLAUDE_FOCUS"
chmod +x "$CLAUDE_FOCUS"
printf '#!/bin/sh\necho "  42 %s/Contents/MacOS/Claude --user-data-dir=%s/ClaudeProfiles/work"\n' "$CLAUDE_APP" "$HOME" > "$tmp/ps"
"$cli" create other >/dev/null
[[ "$(CLAUDE_PS="$tmp/ps" "$cli" open work)" == "focused 42" ]] || fail "opened a second copy of a profile"
[[ "$(CLAUDE_PS="$tmp/ps" "$cli" open other)" == "-n -a "* ]] || fail "another profile was blocked"
[[ "$(CLAUDE_PS="$tmp/ps" "$cli" open original)" == "-n -a $CLAUDE_APP" ]] || fail "a profile counted as the original"
printf '#!/bin/sh\necho "   7 %s/Contents/MacOS/Claude"\n' "$CLAUDE_APP" > "$tmp/ps"
[[ "$(CLAUDE_PS="$tmp/ps" "$cli" open original)" == "focused 7" ]] || fail "opened a second original"
pass "a running account is focused, not opened twice"

# A profile whose data folder is the app's default folder matches an instance started without flags.
mkdir -p "$HOME/Library/Application Support/Claude"
rmdir "$HOME/ClaudeProfiles/other" 2>/dev/null || rm -rf "$HOME/ClaudeProfiles/other"
ln -s "$HOME/Library/Application Support/Claude" "$HOME/ClaudeProfiles/other"
printf '#!/bin/sh\necho "   9 %s/Contents/MacOS/Claude"\n' "$CLAUDE_APP" > "$tmp/ps"
chmod +x "$tmp/ps"
[[ "$(CLAUDE_PS="$tmp/ps" "$cli" open other)" == "focused 9" ]] || fail "default-folder account opened twice"
pass "an account using the default data folder is recognised"

# Version check: record a baseline, then compare after an update.
rm -f "$HOME/ClaudeProfiles/.verified-version"
unset CLAUDE_LINKS
printf '#!/bin/sh\n' > "$tmp/ps"; chmod +x "$tmp/ps"
export CLAUDE_PS="$tmp/ps"
doctor_out() { "$cli" doctor 2>&1 || true; }
/usr/libexec/PlistBuddy -c "Add :CFBundleShortVersionString string 1.0" "$CLAUDE_APP/Contents/Info.plist"
[[ "$(doctor_out)" == *"recorded as working"* ]] || fail "no baseline recorded"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString 2.0" "$CLAUDE_APP/Contents/Info.plist"
[[ "$(doctor_out)" == *"Open your accounts and run doctor again"* ]] || fail "update not noticed"
printf '#!/bin/sh\nif [ "$1" = eww ]; then echo "/x/Claude CLAUDE_CONFIG_DIR=/somewhere/else"; else echo "  42 %s/Contents/MacOS/Claude --user-data-dir=%s/ClaudeProfiles/work"; fi\n' "$CLAUDE_APP" "$HOME" > "$tmp/ps"
chmod +x "$tmp/ps"
out=$(doctor_out)
[[ "$out" == *"is not using"* ]] || fail "wrong config folder not reported: $out"
printf '#!/bin/sh\nif [ "$1" = eww ]; then echo "/x/Claude CLAUDE_CONFIG_DIR=%s/.claude-work"; else echo "  42 %s/Contents/MacOS/Claude --user-data-dir=%s/ClaudeProfiles/work"; fi\n' "$HOME" "$CLAUDE_APP" "$HOME" > "$tmp/ps"
chmod +x "$tmp/ps"
touch "$HOME/ClaudeProfiles/work/Preferences"
[[ "$(doctor_out)" == *"still use their own folders"* ]] || fail "healthy update not accepted"
[[ "$(doctor_out)" == *"matches the last checked version"* ]] || fail "version not remembered"
pass "doctor checks accounts after Claude updates"

# Link routing: the only running account, else the one in front, else ask.
cat > "$tmp/links" <<'SH'
#!/bin/sh
case "$1" in
  front) echo "$FAKE_FRONT" ;;
  ask) shift; echo "asked: $*" >> "$LINKS_LOG"; echo "$FAKE_CHOICE" ;;
  *) echo "$*" >> "$LINKS_LOG" ;;
esac
SH
chmod +x "$tmp/links"
export CLAUDE_LINKS="$tmp/links"
"$cli" link-routing on >/dev/null
[[ "$("$cli" link-routing status)" == on ]] || fail "routing not enabled"
two_apps() { printf '#!/bin/sh\necho "  42 %s/Contents/MacOS/Claude --user-data-dir=%s/ClaudeProfiles/work"\necho "  43 %s/Contents/MacOS/Claude --user-data-dir=%s/ClaudeProfiles/other"\n' "$CLAUDE_APP" "$HOME" "$CLAUDE_APP" "$HOME" > "$tmp/ps"; chmod +x "$tmp/ps"; }
rm -rf "$HOME/ClaudeProfiles/other"; mkdir -p "$HOME/ClaudeProfiles/other"
two_apps
: > "$LINKS_LOG"
FAKE_FRONT=43 CLAUDE_PS="$tmp/ps" "$cli" route "claude://a" >/dev/null
grep -q "forward 43 claude://a" "$LINKS_LOG" || fail "link did not go to the account in front"
! grep -q "^asked" "$LINKS_LOG" || fail "asked although an account was in front"
: > "$LINKS_LOG"
FAKE_FRONT=999 FAKE_CHOICE=work CLAUDE_PS="$tmp/ps" "$cli" route "claude://b" >/dev/null
grep -q "asked: other work" "$LINKS_LOG" && grep -q "forward 42 claude://b" "$LINKS_LOG" || fail "did not ask, or ignored the answer"
: > "$LINKS_LOG"
FAKE_FRONT=999 FAKE_CHOICE='' CLAUDE_PS="$tmp/ps" "$cli" route "claude://c" >/dev/null
! grep -q forward "$LINKS_LOG" || fail "opened a link after the prompt was cancelled"
printf '#!/bin/sh\necho "  42 %s/Contents/MacOS/Claude --user-data-dir=%s/ClaudeProfiles/work"\n' "$CLAUDE_APP" "$HOME" > "$tmp/ps"
: > "$LINKS_LOG"
CLAUDE_PS="$tmp/ps" "$cli" route "claude://d" >/dev/null
grep -q "forward 42 claude://d" "$LINKS_LOG" && ! grep -q "^asked" "$LINKS_LOG" || fail "single running account should get the link"
"$cli" link-routing off >/dev/null
[[ "$("$cli" link-routing status)" == off ]] || fail "routing not disabled"
pass "links open in the account in front, ask when unclear, and can be switched off"

printf '#!/bin/sh\necho "  42 %s/Contents/MacOS/Claude --user-data-dir=%s/ClaudeProfiles/work"\n' "$CLAUDE_APP" "$HOME" > "$tmp/ps"
[[ "$(CLAUDE_PS="$tmp/ps" "$cli" status | tr '\t' ' ' | grep '^work')" == "work running" ]] || fail "status"
pass "status lists accounts"
