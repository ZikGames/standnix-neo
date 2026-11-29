{ den, ... }:
let
  secretsFile = ../../../secrets/rpi5/wifi.yaml;
  hasSecrets = builtins.pathExists secretsFile;

  ssid = "RT-5GPON-DF70";
in
{
  den.aspects.rpi5-wifi = {
    includes = [ den.aspects.sops ];

    nixos =
      { config, lib, ... }:
      {
        networking.wireless = lib.mkIf hasSecrets {
          enable = true;
          interfaces = [ "wld0" ];
          secretsFile = config.sops.templates."wpa-supplicant-secrets.conf".path;
          networks."${ssid}" = {
            pskRaw = "ext:wifi-psk";
          };
        };

        networking.interfaces.wld0.useDHCP = lib.mkIf hasSecrets true;

        sops.secrets.wifi-psk = lib.mkIf hasSecrets {
          sopsFile = secretsFile;
          restartUnits = [ "wpa_supplicant-wld0.service" ];
        };

        sops.templates."wpa-supplicant-secrets.conf" = lib.mkIf hasSecrets {
          content = "wifi-psk=${config.sops.placeholder.wifi-psk}\n";
          mode = "0440";
          group = "wpa_supplicant";
          restartUnits = [ "wpa_supplicant-wld0.service" ];
        };
      };
  };
}
