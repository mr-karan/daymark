# Sourced by the installer, bootstrap and compiler wrappers.
BLOOD_VER=0.0.26
BLOOD_PKG_COMMIT=5e39bf1df33b6f948a10ad29dc8060682bf0233d
WGPU_VER=v29.0.1.1
TC_ROOT="${DAYMARK_TOOLCHAIN_DIR:-$ROOT/.toolchain}"
[[ $TC_ROOT == /* ]] || TC_ROOT="$PWD/$TC_ROOT"
case "$(uname -s)/$(uname -m)" in
  Darwin/arm64)
    PLATFORM=macos-arm64
    TC_SUFFIX=""
    EXPECTED_SHA256=d057a989731a975d68da322a5cee546b72dff5a0553ae9a7df0bf3cdbe2bf028
    ;;
  Linux/x86_64)
    PLATFORM=linux-x86_64
    ARCH=amd64
    WGPU_ARCH=x86_64
    EXPECTED_SHA256=48d8559540831112ae35d5699db990eec5176566eee8e3ac29505fd34e62c1e6
    WGPU_SHA=95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a
    ;;
  Linux/aarch64|Linux/arm64)
    PLATFORM=linux-arm64
    ARCH=arm64
    WGPU_ARCH=aarch64
    EXPECTED_SHA256=5dfb7513c951b806aa32caf6c2bfedefd07e509571634624f5f27062ad219870
    WGPU_SHA=015fcdf1dbae82e614a783cc38017e5399ae0927a889fe9b69c9b664bc61b47a
    ;;
  *) echo "Unsupported platform: $(uname -s)/$(uname -m)" >&2; exit 1 ;;
esac
if [[ $PLATFORM == linux-* ]]; then
  TC_SUFFIX="-$PLATFORM"
  export WGPU_DIR="${WGPU_DIR:-$TC_ROOT/wgpu-$WGPU_VER-$WGPU_ARCH}"
  export BLOOD_CC="${BLOOD_CC:-$ROOT/scripts/clang-wgpu-cc}"
  export BLOOD_CPU="${BLOOD_CPU:-generic}"
fi
LIVE_TC_DIR="$TC_ROOT/live-${BLOOD_PKG_COMMIT:0:9}$TC_SUFFIX"
BLOOD_LINK="$TC_ROOT/blood-$BLOOD_VER$TC_SUFFIX"

sha256() {
  if command -v sha256sum >/dev/null; then sha256sum "$@"
  else shasum -a 256 "$@"; fi
}
