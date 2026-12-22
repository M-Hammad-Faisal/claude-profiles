#!/bin/bash
# Builds "Claude Profiles.app" (universal, ad-hoc signed) into the given folder.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
out="${1:-$root/build}"
app="$out/Claude Profiles.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
for arch in arm64 x86_64; do
  swiftc -O -parse-as-library -target "$arch-apple-macos13.0" \
    -o "$out/ClaudeProfiles-$arch" "$root"/app/Sources/*.swift
done
lipo -create -output "$app/Contents/MacOS/ClaudeProfiles" "$out"/ClaudeProfiles-arm64 "$out"/ClaudeProfiles-x86_64
rm -f "$out"/ClaudeProfiles-arm64 "$out"/ClaudeProfiles-x86_64
cp "$root/bin/claude-profiles" "$app/Contents/Resources/claude-profiles"
cp "$root/app/Icon.icns" "$app/Contents/Resources/Icon.icns"
version=$(sed -n 's/^VERSION="\(.*\)"/\1/p' "$root/bin/claude-profiles")
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>com.claudeprofiles.app</string>
  <key>CFBundleName</key><string>Claude Profiles</string>
  <key>CFBundleExecutable</key><string>ClaudeProfiles</string>
  <key>CFBundleIconFile</key><string>Icon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
</dict></plist>
PLIST
codesign --force --sign - "$app" >/dev/null
echo "Built $app"
