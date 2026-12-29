# Sourced by the installer, bootstrap and compiler wrappers.
BLOOD_VER=0.0.25
BLOOD_PKG_COMMIT=427981f4d5a53da52eaa1f70b75170bd23c2de46
WGPU_VER=v29.0.1.1
TC_ROOT="${DAYMARK_TOOLCHAIN_DIR:-$ROOT/.toolchain}"
[[ $TC_ROOT == /* ]] || TC_ROOT="$PWD/$TC_ROOT"
case "$(uname -s)/$(uname -m)" in
  Darwin/arm64)
    PLATFORM=macos-arm64
    TC_SUFFIX=""
    EXPECTED_SHA256=d480f13c805a11a829297fd5dcc9cb0cef71fbcbbacae87725dd3edaabdbe566
    ;;
  Linux/x86_64)
    PLATFORM=linux-x86_64
    ARCH=amd64
    WGPU_ARCH=x86_64
    EXPECTED_SHA256=0c5e90877eda2a174500dbe02f37b35b0c5e771a7e60919b3eb42cb517fd7e84
    WGPU_SHA=95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a
    ;;
  Linux/aarch64|Linux/arm64)
    PLATFORM=linux-arm64
    ARCH=arm64
    WGPU_ARCH=aarch64
    EXPECTED_SHA256=68a0dd09f4386ee8a39c4120857e015fc94afa1830ca98341bb7a0fb294b2249
    WGPU_SHA=015fcdf1dbae82e614a783cc38017e5399ae0927a889fe9b69c9b664bc61b47a
    ;;
  *) echo "Unsupported platform: $(uname -s)/$(uname -m)" >&2; exit 1 ;;
esac
if [[ $PLATFORM == linux-* ]]; then
  TC_SUFFIX="-$PLATFORM"
  export WGPU_DIR="$TC_ROOT/wgpu-$WGPU_VER-$WGPU_ARCH"
  export BLOOD_CC="$ROOT/scripts/clang-wgpu-cc"
  export BLOOD_CPU="${BLOOD_CPU:-generic}"
fi
LIVE_TC_DIR="$TC_ROOT/live-${BLOOD_PKG_COMMIT:0:9}$TC_SUFFIX"
BLOOD_LINK="$TC_ROOT/blood-$BLOOD_VER$TC_SUFFIX"

sha256() {
  if command -v sha256sum >/dev/null; then sha256sum "$@"
  else shasum -a 256 "$@"; fi
}
