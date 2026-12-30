{
  lib,
  stdenv,
  callPackage,
}:
let
  tc = callPackage ./toolchain.nix { };
in
stdenv.mkDerivation {
  pname = "daymark-sync";
  version = "0.2.0";
  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../workspace.blood
      ../src_store
      ../src_sync
      ../cmd/daymark_sync
    ];
  };
  nativeBuildInputs = tc.compilers;
  buildInputs = tc.sdk;
  BLOOD_CC = tc.syncCC;
  postPatch = ''
    sed -i '/"src",/d; /"cmd\/daymark",/d' workspace.blood
  '';
  buildPhase = tc.build "daymark_sync_cmd.main" "daymark-sync";
  installPhase = ''
    runHook preInstall
    install -Dm755 daymark-sync "$out/bin/daymark-sync"
    runHook postInstall
  '';
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    status=0
    "$out/bin/daymark-sync" >usage 2>&1 || status=$?
    test "$status" = 2
    grep -F 'Usage: daymark-sync serve' usage
    runHook postInstallCheck
  '';
  meta = {
    description = "Standalone sync client and server for Daymark";
    homepage = "https://github.com/mr-karan/daymark";
    inherit (tc) platforms;
    mainProgram = "daymark-sync";
  };
}
