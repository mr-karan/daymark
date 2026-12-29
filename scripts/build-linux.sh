#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
source scripts/toolchain.sh
[[ $PLATFORM == linux-* ]] || { echo 'Run on Linux or use docker-build-linux.sh' >&2; exit 2; }
export SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-1704067200}" LC_ALL=C TZ=UTC
umask 022
bash scripts/bootstrap.sh
mkdir -p out/release .build
stage="$(mktemp -d "$ROOT/.build/linux.XXXXXX")"
sync_stage="$(mktemp -d "$ROOT/.build/sync.XXXXXX")"
trap 'rm -rf "$stage" "$sync_stage"' EXIT
app="$stage/opt/daymark"
bin="$app/bin/daymark"
mkdir -p "$app/bin" "$app/lib" "$app/share/applications" "$app/share/icons"
install -m 755 "$WGPU_DIR/lib/libwgpu_native.so" "$app/lib/"
bash scripts/store.sh build daymark_cmd --release --opt 3 --lto full -o .build/daymark
install -m 755 .build/daymark "$bin"
ldd "$bin" | tee .build/ldd.txt
if grep -q 'not found' .build/ldd.txt || ! grep -F "libwgpu_native.so => $app/" .build/ldd.txt; then
  echo 'Missing libraries or wgpu-native resolved outside the bundle' >&2
  exit 1
fi
if strings "$bin" | grep -F -- "$HOME" > /dev/null; then
  echo 'Home directory embedded in executable' >&2
  exit 1
fi
bash scripts/check-seal.sh "$bin"
version="$("$bin" --version)"
[[ $version == "daymark 0.2.0" ]]
version="${version#daymark }"
name="Daymark-$version-linux-$ARCH"
install -m 644 assets/brand/daymark-logo.png "$app/share/icons/daymark.png"
cat > "$app/share/applications/daymark.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Daymark
Comment=Markdown notes and daily planner
Exec=/opt/daymark/bin/daymark
Icon=/opt/daymark/share/icons/daymark.png
Terminal=false
Categories=Office;Calendar;
StartupWMClass=daymark
Keywords=markdown;notes;planner;tasks;
DESKTOP
mkdir -p "$stage/usr/bin" "$stage/usr/share/applications"
ln -s /opt/daymark/bin/daymark "$stage/usr/bin/daymark"
ln -s /opt/daymark/share/applications/daymark.desktop "$stage/usr/share/applications/daymark.desktop"
tar --sort=name --mtime="@$SOURCE_DATE_EPOCH" --owner=0 --group=0 --numeric-owner -C "$stage" -cf - opt usr \
  | gzip -n > "out/release/$name.tar.gz"
mkdir "$stage/DEBIAN"
cat > "$stage/DEBIAN/control" <<CONTROL
Package: daymark
Version: $version
Architecture: $ARCH
Maintainer: Daymark <dev@daymark.app>
Installed-Size: $(du -sk "$stage" | cut -f1)
Section: utils
Priority: optional
Depends: libc6 (>= 2.38), libgcc-s1, libwayland-client0, libxkbcommon0, libxcb1, libxcb-randr0, libfreetype6, libharfbuzz0b, libfontconfig1, libdbus-1-3, libvulkan1, fonts-dejavu-core
Recommends: mesa-vulkan-drivers
Description: Daymark Markdown notes and daily planner
CONTROL
find "$stage" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +
dpkg-deb --root-owner-group --build "$stage" "out/release/$name.deb"
sync_bin=.build/daymark-sync
sync_name="daymark-sync-$version-linux-$ARCH"
bash scripts/store.sh build daymark_sync_cmd.main --release --opt 3 --lto full -o "$sync_bin"
if strings "$sync_bin" | grep -F -- "$HOME" > /dev/null; then
  echo 'Home directory embedded in daymark-sync executable' >&2
  exit 1
fi
install -m 755 "$sync_bin" "$sync_stage/daymark-sync"
tar --sort=name --mtime="@$SOURCE_DATE_EPOCH" --owner=0 --group=0 --numeric-owner -C "$sync_stage" -cf - daymark-sync \
  | gzip -n > "out/release/$sync_name.tar.gz"
cd out/release
for file in "$name.tar.gz" "$name.deb" "$sync_name.tar.gz"; do
  sha256 "$file" | tee "$file.sha256"
done
