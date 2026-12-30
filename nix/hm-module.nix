{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.daymark;
in
{
  options.programs.daymark = {
    enable = lib.mkEnableOption "Daymark";
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ./package.nix { };
      defaultText = lib.literalExpression "pkgs.callPackage ./package.nix {}";
      description = "Daymark package to install.";
    };
    sync = {
      enable = lib.mkEnableOption "the standalone Daymark sync command";
      package = lib.mkOption {
        type = lib.types.package;
        default = pkgs.callPackage ./sync.nix { };
        defaultText = lib.literalExpression "pkgs.callPackage ./sync.nix {}";
        description = "Daymark sync package to install.";
      };
    };
  };
  config.home.packages =
    lib.optional cfg.enable cfg.package ++ lib.optional cfg.sync.enable cfg.sync.package;
}
