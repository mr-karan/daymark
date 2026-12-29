#!/usr/bin/env bash
# Build the release binary and assemble a signed out/Daymark.app.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

BIN=.build/daymark
APP=out/Daymark.app
ID=dev.mrkaran.daymark
CERT="Daymark Local"

# The compiler links beside its output, so stage outside the bundle that gets signed.
mkdir -p .build
bash scripts/store.sh build daymark_cmd --release --opt 3 --lto full -o "$BIN"
VERSION="$("$BIN" --version | awk '{ print $2 }')"

rm -rf "$APP" out/daymark
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Daymark"
cp assets/brand/Daymark.icns "$APP/Contents/Resources/Daymark.icns"
cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>$ID</string>
  <key>CFBundleName</key><string>Daymark</string>
  <key>CFBundleDisplayName</key><string>Daymark</string>
  <key>CFBundleExecutable</key><string>Daymark</string>
  <key>CFBundleIconFile</key><string>Daymark</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>15.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>LSEnvironment</key>
  <dict>
    <key>MallocSpaceEfficient</key><string>1</string>
  </dict>
</dict>
</plist>
EOF
plutil -lint "$APP/Contents/Info.plist" > /dev/null

identities="$(security find-identity -v -p codesigning 2> /dev/null || true)"
if grep -qF "\"$CERT\"" <<< "$identities"; then
  codesign --force --sign "$CERT" --identifier "$ID" "$APP"
  printf 'signed with %s\n' "$CERT"
else
  codesign --force --sign - --identifier "$ID" -r="designated => identifier \"$ID\"" "$APP"
  printf 'signed ad-hoc (no "%s" identity in the keychain)\n' "$CERT"
fi

bash scripts/check-app.sh "$APP"
ln -s Daymark.app/Contents/MacOS/Daymark out/daymark
printf 'ok: built %s %s (%s bytes executable)\n' "$APP" "$VERSION" "$(stat -f %z "$APP/Contents/MacOS/Daymark")"
