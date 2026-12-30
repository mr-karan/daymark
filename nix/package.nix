{
  lib,
  stdenv,
  callPackage,
  installShellFiles,
  makeBinaryWrapper,
  python3,
  binutils,
  darwin,
  rcodesign,
  imagemagick,
}:
let
  tc = callPackage ./toolchain.nix { };
  inherit (stdenv.hostPlatform) isLinux isDarwin;
in
stdenv.mkDerivation (finalAttrs: {
  pname = "daymark";
  version = "0.2.0";
  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../workspace.blood
      ../src
      ../src_store
      ../cmd/daymark
      ../assets/brand
      ../site/assets/brand/daymark-mark-128.png
      ../scripts/check-seal.sh
    ];
  };
  nativeBuildInputs =
    tc.compilers
    ++ tc.desktopTools
    ++ [
      installShellFiles
      python3
    ]
    ++ lib.optionals isLinux [
      makeBinaryWrapper
      binutils
      imagemagick
    ]
    ++ lib.optionals isDarwin [
      darwin.cctools
      rcodesign
    ];
  buildInputs = tc.sdk ++ tc.desktopInputs;
  BLOOD_CC = tc.cc;
  postPatch = ''
    sed -i '/"src_sync",/d; /"cmd\/daymark_sync",/d' workspace.blood
  '';
  buildPhase = tc.build "daymark_cmd.main" "daymark";
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin"
  ''
  + (
    if isDarwin then
      ''
        app="$out/Applications/Daymark.app/Contents"
        install -Dm755 daymark "$app/MacOS/Daymark"
        install -Dm644 assets/brand/Daymark.icns "$app/Resources/Daymark.icns"
        python3 - "$app/Info.plist" <<'PY'
        import plistlib, sys
        with open(sys.argv[1], "wb") as f:
            plistlib.dump(dict(
                CFBundleIdentifier="dev.mrkaran.daymark",
                CFBundleName="Daymark",
                CFBundleDisplayName="Daymark",
                CFBundleExecutable="Daymark",
                CFBundleIconFile="Daymark",
                CFBundlePackageType="APPL",
                CFBundleInfoDictionaryVersion="6.0",
                CFBundleShortVersionString="${finalAttrs.version}",
                CFBundleVersion="${finalAttrs.version}",
                LSMinimumSystemVersion="15.0",
                LSApplicationCategoryType="public.app-category.productivity",
                NSHighResolutionCapable=True,
                LSEnvironment=dict(MallocSpaceEfficient="1"),
            ), f)
        PY
        ln -s ../Applications/Daymark.app/Contents/MacOS/Daymark "$out/bin/daymark"
      ''
    else
      ''
        install -Dm755 daymark "$out/bin/.daymark-wrapped"
        install -Dm755 ${tc.wgpu}/lib/libwgpu_native.so "$out/lib/libwgpu_native.so"
        makeBinaryWrapper "$out/bin/.daymark-wrapped" "$out/bin/daymark" --inherit-argv0 --prefix LD_LIBRARY_PATH : "${tc.loaderPath}"
        mkdir -p "$out/share/applications"
        cat > "$out/share/applications/daymark.desktop" <<'DESKTOP'
        [Desktop Entry]
        Type=Application
        Name=Daymark
        Comment=Markdown notes and daily planner
        Exec=daymark
        Icon=daymark
        Terminal=false
        Categories=Office;Calendar;
        StartupWMClass=daymark
        Keywords=markdown;notes;planner;tasks;
        DESKTOP
        icons="$out/share/icons/hicolor"
        install -Dm644 site/assets/brand/daymark-mark-128.png "$icons/128x128/apps/daymark.png"
        mkdir -p "$icons/512x512/apps"
        magick assets/brand/daymark-logo.png -resize 512x512 -strip "$icons/512x512/apps/daymark.png"
      ''
  )
  + ''
    for shell in bash fish zsh; do
      "$out/bin/daymark" completions "$shell" > "daymark.$shell"
      installShellCompletion --cmd daymark "--$shell" "daymark.$shell"
    done
    runHook postInstall
  '';
  postFixup = lib.optionalString isDarwin ''
    rcodesign sign "$out/Applications/Daymark.app"
  '';
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    bin="$out/bin/daymark"
    test "$("$bin" --version)" = "daymark ${finalAttrs.version}"
  ''
  + (
    if isLinux then
      ''
        exe="$out/bin/.daymark-wrapped"
        readelf -d "$exe" > dynamic
        resolved=$(ldd "$exe" | awk '$1 == "libwgpu_native.so" { print $3 }')
        test "$(realpath "$resolved")" = "$out/lib/libwgpu_native.so"
        nm -uD "$exe" > /dev/null
        for name in wgpu_native wayland-client xkbcommon xcb xcb-randr freetype harfbuzz fontconfig dbus-1; do
          grep 'NEEDED' dynamic | grep -F "[lib$name.so"
        done
        grep -F '$ORIGIN/../lib' dynamic
      ''
    else
      ''
        exe="$out/Applications/Daymark.app/Contents/MacOS/Daymark"
        otool -L "$exe"
        nm -u "$exe" > /dev/null
      ''
  )
  + ''
    bash scripts/check-seal.sh "$exe"
    setup_out="$(PATH="$out/bin:$PATH" daymark mcp setup --format codex --read-only)"
    printf '%s\n' "$setup_out"
    if grep -F '.daymark-wrapped' <<< "$setup_out"; then
      echo "unexpected .daymark-wrapped in mcp setup output" >&2
      exit 1
    fi
    grep -Eq '^command = "(.*/)?(daymark|Daymark)"$' <<< "$setup_out"
    "$bin" mcp --home "$(mktemp -d)" > replies.jsonl <<'JSON'
    {"jsonrpc":"2.0","id":0,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"daymark-nix","version":"1"}}}
    {"jsonrpc":"2.0","method":"notifications/initialized","params":{}}
    {"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}
    JSON
    python3 - <<'PY'
    import json
    with open("replies.jsonl") as f:
        init, listing = map(json.loads, f)
    assert "result" in init
    tools = listing["result"]["tools"]
    assert len(tools) == 25
    assert sum(t["annotations"]["readOnlyHint"] for t in tools) == 14
    print("mcp ok: 25 tools (14 read-only)")
    PY
    runHook postInstallCheck
  '';
  meta = {
    description = "Offline Markdown notes and daily planner";
    homepage = "https://github.com/mr-karan/daymark";
    inherit (tc) platforms;
    mainProgram = "daymark";
  };
})
