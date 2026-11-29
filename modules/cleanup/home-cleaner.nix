{ ... }:
let
  electronCaches =
    base:
    map (n: "${base}/${n}") [
      "Cache"
      "Code Cache"
      "GPUCache"
      "DawnGraphiteCache"
      "DawnWebGPUCache"
      "GrShaderCache"
    ];

  cleaner =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.standnix.homeCleaner;
      hm = lib.attrByPath [ "home-manager" "users" cfg.user "standnix" ] { } config;
      configFile = pkgs.writeText "home-cleaner.json" (
        builtins.toJSON {
          inherit (cfg) home dryRun links;
          keep = lib.unique (cfg.keep ++ (hm.keep or [ ]));
          drop = lib.unique (cfg.drop ++ (hm.drop or [ ]));
        }
      );
      script = pkgs.writeText "home-cleaner.py" (builtins.readFile ./home-cleaner.py);
    in
    {
      key = "standnix/home-cleaner";

      options.standnix.homeCleaner = {
        enable = lib.mkEnableOption "cleanup of hidden files in the home directory at boot";
        user = lib.mkOption {
          type = lib.types.str;
          default = config.standnix.username;
        };
        home = lib.mkOption {
          type = lib.types.str;
          default = config.standnix.homeDir;
        };
        dryRun = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Only log what would be deleted.";
        };
        keep = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Paths relative to the home directory that are kept entirely.";
        };
        drop = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Subpaths (may contain *) that are deleted even inside kept folders.";
        };
        links = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = { };
          example = {
            ".klei" = ".local/data/klei";
          };
          description = "Links `~/<key>` -> `~/<value>`, created after cleanup.";
        };
      };

      config = lib.mkIf cfg.enable {
        systemd.services.home-cleaner = {
          description = "Cleanup of hidden files in ${cfg.home}";
          wantedBy = [ "multi-user.target" ];
          before = [
            "home-manager-${cfg.user}.service"
            "display-manager.service"
            "systemd-user-sessions.service"
          ];
          unitConfig.RequiresMountsFor = [ cfg.home ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStart = "${pkgs.python3}/bin/python3 ${script} ${configFile} /var/log/home-cleaner.log";
          };
        };
      };
    };

  hmOptions =
    { lib, ... }:
    {
      key = "standnix/home-cleaner-hm";
      options.standnix = {
        keep = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Paths relative to the home directory that home-cleaner does not erase.";
        };
        drop = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Subpaths inside kept folders that home-cleaner still deletes.";
        };
      };
    };
in
{
  den.aspects.home-cleaner = {
    nixos =
      { lib, ... }:
      {
        imports = [ cleaner ];

        standnix.homeCleaner = {
          enable = lib.mkDefault true;

          keep = [
            ".ssh"
            ".gnupg"
            ".claude"
            ".claude.json"
            ".config/sops"
            ".local/share/keyrings"
            ".local/share/kwalletd"
            ".zsh_history"
            ".bash_history"
            ".local/data"

            ".lgp"
            ".openra"
            ".srb2"
            ".SWDTeam"
            ".minecraft"
            ".local/share/bedrock-on-linux"
            ".local/share/com.emerald.legacy"
            ".local/share/umu"
            ".local/share/v2rayN"
            ".local/share/TelegramDesktop"
            ".config/discord"
            ".config/vesktop"
            ".config/steamtinkerlaunch"

            ".cargo"
            ".gradle"
            ".nuget"
            ".local/share/NuGet"
          ];

          drop =
            electronCaches ".config/discord"
            ++ electronCaches ".config/vesktop"
            ++ [ ".local/share/TelegramDesktop/tdata/user_data/media_cache" ];
        };
      };

    homeManager.imports = [ hmOptions ];
  };
}
