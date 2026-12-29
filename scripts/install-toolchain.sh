#!/usr/bin/env bash
# Download, SHA-256-verify, and unpack Blood, pinned upstream pkg/* and Linux wgpu-native.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/toolchain.sh"
BLOOD_REPO="anomalyco/blood"
BLOOD_GIT_URL="${BLOOD_GIT_URL:-https://github.com/${BLOOD_REPO}.git}"
BLOOD_TAG="v${BLOOD_VER}"
PKG_DIRS=(
  pkg/abi
  pkg/color
  pkg/gpu
  pkg/motion
  pkg/objc
  pkg/ui
  pkg/bsqlite
  pkg/fuzzy
  pkg/diff
  pkg/time
  pkg/verify
  pkg/jsonrpc
  pkg/mcp
  pkg/image
  pkg/html
  pkg/schedule
  pkg/tls
  pkg/http
)

FORCE=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --force) FORCE=1; shift ;;
    *) printf 'usage: scripts/install-toolchain.sh [--force]\n' >&2; exit 2 ;;
  esac
done

TAR_NAME="blood-${BLOOD_VER}-${PLATFORM}.tar.gz"
BLOOD_URL="https://github.com/${BLOOD_REPO}/releases/download/${BLOOD_TAG}/${TAR_NAME}"
DEST="$LIVE_TC_DIR"
STAMP="$DEST/.sha256"

verify_sha256() {
  local expected="$1"
  local file="$2"
  printf '%s  %s\n' "$expected" "$file" | sha256 -c - >/dev/null
}

rm_tree_writable() {
  local target="$1"
  if [[ -e "$target" && ! -L "$target" && -d "$target" ]]; then
    find -P "$target" -type d -exec chmod u+w {} + 2>/dev/null || true
  fi
  rm -rf "$target"
}

install_compiler() {
  if [[ "$FORCE" -eq 0 && -x "$DEST/bin/blood" && -f "$STAMP" && "$(tr -d '\r' < "$STAMP")" == "$EXPECTED_SHA256" ]]; then
    return 0
  fi
  local tmp
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/blood-tc.XXXXXX")"
  trap 'rm_tree_writable "$tmp"' RETURN
  local tarball="$tmp/$TAR_NAME"
  printf 'Downloading %s...\n' "$BLOOD_URL" >&2
  curl -fsSL --retry 3 --retry-delay 2 "$BLOOD_URL" -o "$tarball"
  verify_sha256 "$EXPECTED_SHA256" "$tarball"
  local unpack="$tmp/unpack"
  mkdir -p "$unpack"
  tar -xzf "$tarball" -C "$unpack"
  local src_root="$unpack"
  local entry_count
  entry_count="$(find "$unpack" -mindepth 1 -maxdepth 1 | wc -l | tr -d ' ')"
  if [[ "$entry_count" == "1" ]]; then
    local only
    only="$(find "$unpack" -mindepth 1 -maxdepth 1)"
    if [[ -d "$only" ]]; then
      src_root="$only"
    fi
  fi
  mkdir -p "$DEST"
  if [[ -x "$src_root/blood" && -s "$src_root/std-store/sysroot.k2" ]]; then
    rm_tree_writable "$DEST/bin"
    mkdir -p "$DEST/bin"
    cp -R "$src_root/." "$DEST/bin/"
  elif [[ -x "$src_root/bin/blood" ]]; then
    rm_tree_writable "$DEST/bin"
    cp -R "$src_root/." "$DEST/"
  else
    printf 'install-toolchain.sh: unexpected tarball layout in %s\n' "$TAR_NAME" >&2
    find "$src_root" -maxdepth 3 >&2
    exit 1
  fi
  chmod +x "$DEST/bin/blood"
  printf '%s\n' "$EXPECTED_SHA256" > "$STAMP"
}

install_pkg_bundle() {
  local pkg_dest="$DEST/pkg"
  local pkg_rev="$pkg_dest/.pkg-revision"
  if [[ "$FORCE" -eq 0 && -f "$pkg_rev" && "$(tr -d '\r' < "$pkg_rev")" == "$BLOOD_PKG_COMMIT" \
        && -f "$pkg_dest/ui/package.blood" && -f "$pkg_dest/bsqlite/package.blood" \
        && -f "$pkg_dest/fuzzy/package.blood" && -f "$pkg_dest/diff/package.blood" \
        && -f "$pkg_dest/time/package.blood" \
        && -f "$pkg_dest/jsonrpc/package.blood" \
        && -f "$pkg_dest/mcp/package.blood" \
        && -f "$pkg_dest/html/package.blood" \
        && -f "$pkg_dest/schedule/package.blood" \
        && -f "$pkg_dest/tls/package.blood" \
        && -f "$pkg_dest/tls/io/package.blood" \
        && -f "$pkg_dest/http/package.blood" \
        && -f "$pkg_dest/image/package.blood" ]]; then
    return 0
  fi
  local tmp
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/blood-pkg.XXXXXX")"
  trap 'rm_tree_writable "$tmp"' RETURN
  local repo_dir="$tmp/blood.git"
  local unpack="$tmp/unpack"
  mkdir -p "$repo_dir" "$unpack"
  printf 'Fetching pinned pkg/* from %s (%s)...\n' "$BLOOD_GIT_URL" "${BLOOD_PKG_COMMIT:0:10}" >&2
  git -C "$repo_dir" init --bare -q
  git -C "$repo_dir" remote add origin "$BLOOD_GIT_URL"
  git -C "$repo_dir" fetch --depth 1 --filter=blob:none --no-tags -q origin "$BLOOD_PKG_COMMIT"
  git -C "$repo_dir" archive "$BLOOD_PKG_COMMIT" "${PKG_DIRS[@]}" | tar -x -C "$unpack"
  rm_tree_writable "$pkg_dest"
  mkdir -p "$pkg_dest"
  cp -R "$unpack/pkg/." "$pkg_dest/"
  printf '%s\n' "$BLOOD_PKG_COMMIT" > "$pkg_rev"
}

install_wgpu() {
  if [[ $FORCE == 0 && -f "$WGPU_DIR/lib/libwgpu_native.so" && -f "$WGPU_DIR/include/webgpu/wgpu.h" &&
        "$(cat "$WGPU_DIR/.sha256" 2>/dev/null || true)" == "$WGPU_SHA" ]]; then
    return
  fi
  local tmp zip="wgpu-linux-$WGPU_ARCH-release.zip"
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/daymark-wgpu.XXXXXX")"
  trap 'rm_tree_writable "$tmp"' RETURN
  curl -fsSL --retry 3 "https://github.com/gfx-rs/wgpu-native/releases/download/$WGPU_VER/$zip" -o "$tmp/$zip"
  verify_sha256 "$WGPU_SHA" "$tmp/$zip"
  unzip -q "$tmp/$zip" 'include/*' 'lib/libwgpu_native.so' -d "$tmp/unpacked"
  mkdir -p "$WGPU_DIR"
  cp -R "$tmp/unpacked/." "$WGPU_DIR/"
  printf '%s\n' "$WGPU_SHA" > "$WGPU_DIR/.sha256"
}

install_compiler
install_pkg_bundle
if [[ $PLATFORM == linux-* ]]; then install_wgpu; fi
printf 'Installed Blood %s (%s) at %s\n' "$BLOOD_VER" "${BLOOD_PKG_COMMIT:0:10}" "$DEST"
