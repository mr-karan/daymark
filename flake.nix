{
  description = "Daymark Markdown planner and optional sync service";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      forAllSystems = lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      pkgsFor = system: nixpkgs.legacyPackages.${system};
      packagesFor = final: {
        daymark = final.callPackage ./nix/package.nix { };
        daymark-sync = final.callPackage ./nix/sync.nix { };
      };
    in
    {
      overlays.default = final: _: packagesFor final;
      packages = forAllSystems (
        system:
        let
          packages = packagesFor (pkgsFor system);
        in
        packages // { default = packages.daymark; }
      );
      apps = forAllSystems (
        system:
        lib.mapAttrs (_: package: {
          type = "app";
          program = lib.getExe package;
          inherit (package) meta;
        }) self.packages.${system}
      );
      homeManagerModules = rec {
        default = daymark;
        daymark = import ./nix/hm-module.nix;
      };
      nixosModules = rec {
        default = daymark-sync;
        daymark-sync = import ./nix/nixos-module.nix;
      };
      devShells = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          tc = pkgs.callPackage ./nix/toolchain.nix { };
        in
        {
          default = pkgs.mkShell {
            packages =
              tc.compilers
              ++ tc.desktopTools
              ++ (with pkgs; [
                python3
                sqlite
                nixfmt
                deadnix
              ]);
            buildInputs = tc.sdk ++ tc.desktopInputs;
            shellHook = ''
              export BLOOD_TOOLCHAIN=local BLOOD_CC=${tc.cc}
              export BLOOD_PKG_SOURCE=${tc.pkgSource}/pkg
              ${lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
                export WGPU_DIR=${tc.wgpu} BLOOD_CPU=generic
              ''}
            '';
          };
        }
      );
      checks = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          nixFiles = lib.fileset.toSource {
            root = ./.;
            fileset = lib.fileset.fileFilter (file: file.hasExt "nix") ./.;
          };
        in
        {
          inherit (self.packages.${system}) daymark daymark-sync;
          nixfmt = pkgs.runCommand "daymark-nixfmt" { nativeBuildInputs = [ pkgs.nixfmt ]; } ''
            find ${nixFiles} -name '*.nix' -print0 | xargs -0 nixfmt --check
            touch "$out"
          '';
          deadnix = pkgs.runCommand "daymark-deadnix" { nativeBuildInputs = [ pkgs.deadnix ]; } ''
            deadnix --fail ${nixFiles}
            touch "$out"
          '';
        }
      );
      formatter = forAllSystems (system: (pkgsFor system).nixfmt-tree);
    };
}
