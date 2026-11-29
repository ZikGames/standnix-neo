{ self, den, ... }:
{
  den.aspects.skylib-backend = {
    includes = [ den.aspects.selfhost ];

    nixos =
      { pkgs, lib, ... }:
      let
        pkg = self.packages.${pkgs.stdenv.hostPlatform.system}.skylib-backend;
        state = "/var/lib/skylib-backend";
        port = 8085;
      in
      {
        selfhost.vhosts.skylib.port = port;

        users.users.skylib = {
          isSystemUser = true;
          group = "skylib";
          home = state;
        };
        users.groups.skylib = { };

        services.postgresql = {
          enable = true;
          ensureDatabases = [ "skylib" ];
          ensureUsers = [
            {
              name = "skylib";
              ensureDBOwnership = true;
            }
          ];
        };

        systemd.services.skylib-backend = {
          description = "Skylib backend (alternative Bluesky frontend)";
          wantedBy = [ "multi-user.target" ];
          wants = [ "network-online.target" ];
          after = [
            "network-online.target"
            "postgresql.target"
            "postgresql.service"
          ];

          preStart = ''
            ln -sfn ${pkg}/share/skylib-backend/templates ${state}/templates
            ln -sfn ${pkg}/share/skylib-backend/static ${state}/static
            [ -e ${state}/config.toml ] || install -m 640 ${pkg}/share/skylib-backend/config.example.toml ${state}/config.toml
          '';

          environment.DATABASE_URL = "postgres:///skylib?host=/run/postgresql&user=skylib";

          serviceConfig = {
            ExecStart = lib.getExe pkg;
            User = "skylib";
            Group = "skylib";
            StateDirectory = "skylib-backend";
            WorkingDirectory = state;
            Restart = "on-failure";

            NoNewPrivileges = true;
            PrivateTmp = true;
            ProtectSystem = "strict";
            ProtectHome = true;
          };
        };
      };
  };
}
