#!/usr/bin/env bash
# Package out/Daymark.app into a verified zip and dmg under out/release/.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP=out/Daymark.app
OUT=out/release
if [[ ! -d "$APP" ]]; then
  echo "release.sh: $APP is missing; run scripts/build.sh first" >&2
  exit 1
fi
bash scripts/check-app.sh "$APP"

VERSION="$(plutil -extract CFBundleShortVersionString raw -o - "$APP/Contents/Info.plist")"
ARCH="$(lipo -archs "$APP/Contents/MacOS/Daymark" | xargs | tr ' ' '-')"
NAME="Daymark-$VERSION-$ARCH"

WORK="$(mktemp -d -t daymark-release)"
cleanup() {
  hdiutil detach -quiet "$WORK/mount" 2> /dev/null || true
  rm -rf "$WORK"
}
trap cleanup EXIT

mkdir -p "$OUT"
rm -f "$OUT/$NAME.zip" "$OUT/$NAME.zip.sha256" "$OUT/$NAME.dmg" "$OUT/$NAME.dmg.sha256"

SYNC_BIN=.build/daymark-sync
SYNC_NAME="daymark-sync-$VERSION-$ARCH"
rm -f "$OUT/$SYNC_NAME.tar.gz" "$OUT/$SYNC_NAME.tar.gz.sha256"
bash scripts/store.sh build daymark_sync_cmd.main --release --opt 3 --lto full -o "$SYNC_BIN"
sync_leaks="$(strings - "$SYNC_BIN" | grep -F "$HOME" || true)"
if [[ -n "$sync_leaks" ]]; then
  printf 'release.sh FAIL: %s embeds %s lines containing $HOME:\n%s\n' "$SYNC_BIN" "$(printf '%s\n' "$sync_leaks" | wc -l | tr -d ' ')" "$sync_leaks" >&2
  exit 1
fi
mkdir "$WORK/sync"
install -m 755 "$SYNC_BIN" "$WORK/sync/daymark-sync"
COPYFILE_DISABLE=1 tar -czf "$OUT/$SYNC_NAME.tar.gz" -C "$WORK/sync" daymark-sync

ditto -c -k --norsrc --noextattr --noqtn --keepParent "$APP" "$OUT/$NAME.zip"
ditto -x -k "$OUT/$NAME.zip" "$WORK/unzipped"
bash scripts/check-app.sh "$WORK/unzipped/Daymark.app"

mkdir "$WORK/volume"
ditto --norsrc --noextattr --noqtn "$APP" "$WORK/volume/Daymark.app"
ln -s /Applications "$WORK/volume/Applications"
hdiutil create -quiet -volname Daymark -srcfolder "$WORK/volume" -fs HFS+ -format ULFO "$OUT/$NAME.dmg"
hdiutil verify -quiet "$OUT/$NAME.dmg"
hdiutil attach -quiet -readonly -nobrowse -noautoopen -mountpoint "$WORK/mount" "$OUT/$NAME.dmg"
bash scripts/check-app.sh "$WORK/mount/Daymark.app"
hdiutil detach -quiet "$WORK/mount"

app_bytes="$(find "$APP" -type f -exec stat -f %z {} + | awk '{ sum += $1 } END { print sum }')"
printf '%s  %s bytes in %s files  executable sha256 %s\n' "$APP" "$app_bytes" \
  "$(find "$APP" -type f | wc -l | tr -d ' ')" "$(shasum -a 256 "$APP/Contents/MacOS/Daymark" | awk '{ print $1 }')"
for file in "$NAME.zip" "$NAME.dmg" "$SYNC_NAME.tar.gz"; do
  (cd "$OUT" && shasum -a 256 "$file" > "$file.sha256")
  printf '%s  %s bytes  sha256 %s\n' "$OUT/$file" "$(stat -f %z "$OUT/$file")" "$(awk '{ print $1 }' "$OUT/$file.sha256")"
done
