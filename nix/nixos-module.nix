{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.daymark-sync;
  runtimePath = lib.types.addCheck (lib.types.pathWith {
    absolute = true;
    inStore = false;
  }) (path: builtins.isString path && !lib.hasPrefix builtins.storeDir path);
  managed = lib.hasPrefix "/var/lib/" cfg.dataDir;
in
{
  options.services.daymark-sync = {
    enable = lib.mkEnableOption "the Daymark sync server";
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ./sync.nix { };
      defaultText = lib.literalExpression "pkgs.callPackage ./sync.nix {}";
      description = "Daymark sync package to run.";
    };
    bind = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1:8787";
      description = "IPv4 address and port to listen on.";
    };
    dataDir = lib.mkOption {
      type = runtimePath;
      default = "/var/lib/daymark-sync";
      description = "Directory for sync.sqlite. DynamicUser uses an ephemeral UID and ProtectHome blocks /home, so outside /var/lib/ set systemd.services.daymark-sync.serviceConfig.User (and Group) with a writable directory.";
    };
    tokenFile = lib.mkOption {
      type = lib.types.nullOr runtimePath;
      default = null;
      example = "/run/secrets/daymark-sync";
      description = "Absolute path to a file containing the bearer token. Use a quoted path outside the Nix store.";
    };
    allowUnauth = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Allow requests without a bearer token when tokenFile is unset.";
    };
  };
  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.allowUnauth || cfg.tokenFile != null;
        message = "Set services.daymark-sync.tokenFile or explicitly enable services.daymark-sync.allowUnauth.";
      }
    ];
    systemd.services.daymark-sync = {
      description = "Daymark sync server";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];
      script = ''
        ${lib.optionalString (cfg.tokenFile != null) ''
          DAYMARK_SYNC_TOKEN=$(tr -d '\r\n' < "$CREDENTIALS_DIRECTORY/token")
          test -n "$DAYMARK_SYNC_TOKEN"
          export DAYMARK_SYNC_TOKEN
        ''}
        exec ${lib.getExe cfg.package} serve --data ${lib.escapeShellArg cfg.dataDir} --bind ${lib.escapeShellArg cfg.bind} ${
          lib.optionalString (cfg.allowUnauth && cfg.tokenFile == null) "--allow-unauth"
        }
      '';
      serviceConfig = {
        LoadCredential = lib.optional (cfg.tokenFile != null) "token:${cfg.tokenFile}";
        DynamicUser = true;
        StateDirectory = if managed then lib.removePrefix "/var/lib/" cfg.dataDir else "daymark-sync";
        StateDirectoryMode = "0700";
        ReadWritePaths = lib.optional (!managed) cfg.dataDir;
        ProtectSystem = "strict";
        ProtectHome = true;
        NoNewPrivileges = true;
        PrivateTmp = true;
        UMask = "0077";
        Restart = "on-failure";
        RestartSec = "5s";
      };
    };
  };
}
