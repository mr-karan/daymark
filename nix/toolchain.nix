{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  fetchFromGitHub,
  autoPatchelfHook,
  unzip,
  llvmPackages_19,
  llvmPackages,
  apple-sdk_15,
  darwinMinVersionHook,
  writeShellScript,
  wayland,
  libxkbcommon,
  libxcb,
  libx11,
  harfbuzz,
  fontconfig,
  freetype,
  dbus,
  vulkan-loader,
  vulkan-headers,
  pkg-config,
}:
let
  bloodVersion = "0.0.26";
  bloodPkgCommit = "5e39bf1df33b6f948a10ad29dc8060682bf0233d";
  wgpuVersion = "v29.0.1.1";
  targets = {
    aarch64-darwin = {
      platform = "macos-arm64";
      hash = "sha256-0FepiXMal11o2jIqXO5Ua3Lf9aBVOumn3wvzzb4r8Cg=";
    };
    x86_64-linux = {
      platform = "linux-x86_64";
      hash = "sha256-SNhVlUCDERKuNdVpnbmQ7sUXZWbu6OOsKVBf005iweY=";
      wgpuArch = "x86_64";
      wgpuHash = "sha256-laTZDAcQBamNA+qzSL6qawfhbrANHc25+DSPdeuX7Fo=";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      hash = "sha256-Xft1E8lRuAaqMsr2wr/t79B+UJVxY0Yk9fJwYq0hmHA=";
      wgpuArch = "aarch64";
      wgpuHash = "sha256-AV/N8duuguYUp4PMOAF+U5muCSeoif6bacm2ZLxhtHo=";
    };
  };
  target = targets.${stdenv.hostPlatform.system};
  inherit (stdenv.hostPlatform) isLinux isDarwin;
  blood = stdenvNoCC.mkDerivation {
    pname = "blood";
    version = bloodVersion;
    src = fetchurl {
      url = "https://github.com/anomalyco/blood/releases/download/v${bloodVersion}/blood-${bloodVersion}-${target.platform}.tar.gz";
      inherit (target) hash;
    };
    nativeBuildInputs = lib.optionals isLinux [ autoPatchelfHook ];
    buildInputs = lib.optionals isLinux [ stdenv.cc.cc.lib ];
    dontStrip = true;
    unpackPhase = ''
      mkdir release
      tar -xzf "$src" -C release
      cd release
    '';
    installPhase = ''
      runHook preInstall
      entries=(*)
      if (( ''${#entries[@]} == 1 )) && [[ -d $entries ]]; then cd "$entries"; fi
      mkdir -p "$out/bin"
      if [[ -x blood && -s std-store/sysroot.k2 ]]; then
        cp -R . "$out/bin/"
      else
        test -x bin/blood
        cp -R . "$out/"
      fi
      runHook postInstall
    '';
  };
  pkgSource = fetchFromGitHub {
    owner = "anomalyco";
    repo = "blood";
    rev = bloodPkgCommit;
    sparseCheckout = [ "pkg" ];
    hash = "sha256-XK+bGV7r2DRj5/ps/ML+DxtFhPGEptSoxHh8GrVZQco=";
  };
  pkgDirs = [
    "abi"
    "color"
    "gpu"
    "motion"
    "objc"
    "ui"
    "bsqlite"
    "fuzzy"
    "diff"
    "time"
    "verify"
    "jsonrpc"
    "mcp"
    "image"
    "html"
    "schedule"
    "tls"
    "http"
  ];
  wgpu = stdenvNoCC.mkDerivation {
    pname = "wgpu-native";
    version = lib.removePrefix "v" wgpuVersion;
    src = fetchurl {
      url = "https://github.com/gfx-rs/wgpu-native/releases/download/${wgpuVersion}/wgpu-linux-${target.wgpuArch}-release.zip";
      hash = target.wgpuHash;
    };
    nativeBuildInputs = [
      unzip
      autoPatchelfHook
    ];
    buildInputs = [ stdenv.cc.cc.lib ];
    dontUnpack = true;
    installPhase = ''
      unzip -q "$src" 'include/*' 'lib/libwgpu_native.so' -d "$out"
    '';
  };
  llvm = if isLinux then llvmPackages_19 else llvmPackages;
  desktopLibs = [
    wayland
    libxkbcommon
    libxcb
    harfbuzz
    fontconfig
    freetype
    dbus
    vulkan-loader
  ];
  compiler =
    desktop:
    if isDarwin then
      "${llvm.clang}/bin/clang"
    else
      writeShellScript "daymark-clang" ''
        set -eu
        flags=()
        ${lib.optionalString desktop ''
          cflags=$(pkg-config --cflags wayland-client xkbcommon xcb xcb-randr harfbuzz fontconfig freetype2 dbus-1 vulkan)
          flags+=(-DUI_LINUX_HAS_WGPU=1 -I${wgpu}/include $cflags)
        ''}
        case " $* " in
          *" -c "*|*" -E "*|*" -S "*|*" -v "*|*" --version "*) ;;
          *)
            flags+=(--ld-path=${llvm.lld}/bin/ld.lld
                    -Wl,--dynamic-linker,${llvm.clang.bintools.dynamicLinker}
                    -Wl,-rpath,${
                      lib.makeLibraryPath [
                        stdenv.cc.cc.lib
                        stdenv.cc.libc
                      ]
                    })
            ${lib.optionalString desktop ''
              if [ "''${DAYMARK_TEST_LINK:-0}" = 1 ]; then flags+=(-Wl,-rpath,${wgpu}/lib); fi
              flags+=('-Wl,-rpath,$ORIGIN/../lib:${lib.makeLibraryPath desktopLibs}'
                      -L${wgpu}/lib ${lib.concatMapStringsSep " " (p: "-L${lib.getLib p}/lib") desktopLibs})
            ''}
            ;;
        esac
        exec ${llvm.clang}/bin/clang "''${flags[@]}" "$@"
      '';
in
{
  inherit
    blood
    bloodVersion
    bloodPkgCommit
    pkgDirs
    pkgSource
    wgpu
    ;
  tcSuffix = if isDarwin then "" else "-${target.platform}";
  cc = compiler true;
  syncCC = compiler false;
  platforms = builtins.attrNames targets;
  compilers = [
    blood
    llvm.clang
    llvm.lld
  ];
  sdk = lib.optionals isDarwin [
    apple-sdk_15
    (darwinMinVersionHook "15.0")
  ];
  desktopInputs = lib.optionals isLinux (
    desktopLibs
    ++ [
      wgpu
      vulkan-headers
    ]
  );
  desktopTools = lib.optionals isLinux [ pkg-config ];
  loaderPath = lib.makeLibraryPath [
    vulkan-loader
    wayland
    libxkbcommon
    libxcb
    libx11
  ];
  build = entry: name: ''
    runHook preBuild
    export HOME="$TMPDIR" BLOOD_TOOLCHAIN=local BLOOD_DB="$TMPDIR/.blood/store"
    mkdir -p "$BLOOD_DB" pkg
    for dir in ${lib.escapeShellArgs pkgDirs}; do
      cp -R "${pkgSource}/pkg/$dir" pkg/
    done
    chmod -R u+w pkg
    ${lib.optionalString isLinux ''
      export BLOOD_CPU=generic
      substituteInPlace pkg/ui/package.blood \
        --replace-fail ', "-I/usr/include/freetype2", "-I/usr/include/harfbuzz", "-I/usr/local/include"' "" \
        --replace-fail 'ld_flags: ["-L/usr/local/lib", "-Wl,-rpath,/usr/local/lib"]' ""
    ''}
    blood --db "$BLOOD_DB" --store-branch main build ${entry} --release --opt 3 --lto full -o ${name}
    runHook postBuild
  '';
}
