{
  den.aspects.gmod-server.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.services.gmod-server;
      installDir = "${cfg.dataDir}/server";
      withToken = cfg.tokenFile != null;

      launchArgs = [
        "-game"
        "garrysmod"
        "-console"
        "-norestart"
        "-port"
        (toString cfg.port)
        "-tickrate"
        (toString cfg.tickrate)
        "+maxplayers"
        (toString cfg.maxPlayers)
        "+gamemode"
        cfg.gamemode
        "+map"
        cfg.map
      ]
      ++ lib.optionals (cfg.workshopCollection != null) [
        "+host_workshop_collection"
        (toString cfg.workshopCollection)
      ]
      ++ cfg.extraArgs;

      update = pkgs.writeShellScript "gmod-server-update" ''
        mkdir -p ${lib.escapeShellArg installDir}
        ${lib.optionalString (
          !cfg.autoUpdate
        ) "[ -e ${lib.escapeShellArg "${installDir}/${cfg.entrypoint}"} ] && exit 0"}
        exec ${pkgs.steamcmd}/bin/steamcmd \
          +@ShutdownOnFailedCommand 1 \
          +force_install_dir ${lib.escapeShellArg installDir} \
          +login anonymous \
          +app_update 4020 ${
            lib.optionalString (cfg.branch != "public") "-beta ${lib.escapeShellArg cfg.branch}"
          } \
          +quit
      '';

      run = pkgs.writeShellScript "gmod-server-run" ''
        cd ${lib.escapeShellArg installDir}
        extra=()
        ${lib.optionalString withToken ''extra=(+sv_setsteamaccount "$(< "$CREDENTIALS_DIRECTORY/token")")''}
        exec ${pkgs.steam-run}/bin/steam-run ${lib.escapeShellArg "${installDir}/${cfg.entrypoint}"} ${lib.escapeShellArgs launchArgs} "''${extra[@]}"
      '';
    in
    {
      options.services.gmod-server = {
        dataDir = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/garrys-mod";
          description = "Directory holding the installation and the Garry's Mod data.";
        };
        branch = lib.mkOption {
          type = lib.types.str;
          default = "public";
          example = "x86-64";
          description = "Steam branch of app 4020 to install.";
        };
        entrypoint = lib.mkOption {
          type = lib.types.enum [
            "srcds_run"
            "srcds_run64"
          ];
          default = "srcds_run";
          description = "Launch script inside dataDir/server; srcds_run64 is the 64-bit build.";
        };
        port = lib.mkOption {
          type = lib.types.port;
          default = 27015;
          description = "Game port (UDP) and RCON port (TCP).";
        };
        gamemode = lib.mkOption {
          type = lib.types.str;
          default = "sandbox";
          description = "Gamemode passed to +gamemode.";
        };
        map = lib.mkOption {
          type = lib.types.str;
          default = "gm_construct";
          description = "Map loaded at start.";
        };
        maxPlayers = lib.mkOption {
          type = lib.types.ints.between 1 128;
          default = 16;
          description = "Player limit.";
        };
        tickrate = lib.mkOption {
          type = lib.types.ints.between 1 1000;
          default = 66;
          description = "Server tickrate in ticks per second.";
        };
        workshopCollection = lib.mkOption {
          type = lib.types.nullOr lib.types.ints.positive;
          default = null;
          description = "Workshop collection id served to clients; null disables it.";
        };
        extraArgs = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Extra arguments appended after the generated ones.";
        };
        tokenFile = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = ''
            File holding a Steam game server login token, read through systemd
            credentials. null starts the server without one.
          '';
        };
        autoUpdate = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run steamcmd before each start; with false the update is skipped once the entrypoint exists.";
        };
        autoStart = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Start the server at boot.";
        };
        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Open the game port in the firewall, both UDP and TCP.";
        };
      };

      config = {
        users.users.garrys-mod = {
          isSystemUser = true;
          group = "garrys-mod";
          home = cfg.dataDir;
        };
        users.groups.garrys-mod = { };

        systemd.tmpfiles.rules = [ "d ${cfg.dataDir} 0750 garrys-mod garrys-mod -" ];

        networking.firewall = {
          # The game itself speaks UDP; RCON and the HTTP fastdl listen on TCP.
          allowedUDPPorts = lib.optional cfg.openFirewall cfg.port;
          allowedTCPPorts = lib.optional cfg.openFirewall cfg.port;
        };

        systemd.services.gmod-server = {
          description = "Garry's Mod dedicated server";
          wantedBy = lib.optional cfg.autoStart "multi-user.target";
          wants = [ "network-online.target" ];
          after = [ "network-online.target" ];
          environment.HOME = cfg.dataDir;
          serviceConfig = {
            User = "garrys-mod";
            Group = "garrys-mod";
            ExecStartPre = update;
            ExecStart = run;
            LoadCredential = lib.optional withToken "token:${cfg.tokenFile}";
            Restart = "on-failure";
            RestartSec = 10;
            TimeoutStartSec = "1h";
            TimeoutStopSec = 30;
            KillSignal = "SIGINT";
            UMask = "027";
            Nice = 10;
            NoNewPrivileges = true;
            PrivateTmp = true;
          };
        };
      };
    };
}
