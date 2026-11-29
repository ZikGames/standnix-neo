{ den, ... }:
let
  secretsFile = ../../secrets/rpi5/syncthing.yaml;
  hasSecrets = builtins.pathExists secretsFile;
in
{
  den.aspects.syncthing-server = {
    includes = [ den.aspects.sops ];

    nixos =
      {
        config,
        lib,
        ...
      }:
      {
        sops.secrets = lib.mkIf hasSecrets {
          syncthing-gui-password = {
            sopsFile = secretsFile;
            owner = "zik";
            restartUnits = [ "syncthing.service" ];
          };
        };

        services.syncthing = {
          enable = true;
          openDefaultPorts = true;
          user = "zik";
          guiPasswordFile = lib.mkIf hasSecrets config.sops.secrets.syncthing-gui-password.path;
          settings = {
            gui.user = "zik";
            relaysEnabled = false;
            devices = {
              "redmi-13C" = {
                id = "HXIV4EF-KAKOS2Z-MGBOIVX-GTQTENZ-2A55KVD-FZG6TVN-24BB5H5-M5MLWQN";
              };
              "zik-pc" = {
                id = "VWZBSZT-B7ZRWVE-4OCBEIZ-DR4SBY3-WLN4WF7-4ZPNOX7-Q23BTVV-DAWAAAY";
              };
            };
            folders = {
              "shared" = {
                path = "${config.standnix.homeDir}/shared";
                devices = [
                  "redmi-13C"
                  "zik-pc"
                ];
                type = "receiveonly";
                versioning = {
                  type = "staggered";
                  params = {
                    cleanInterval = "3600";
                    maxAge = "2592000";
                  };
                };
              };
            };
          };
        };
      };
  };
}
