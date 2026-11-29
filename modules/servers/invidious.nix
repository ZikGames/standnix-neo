{ den, ... }:
let
  secretsFile = ../../secrets/rpi5/invidious.yaml;
  hasSecrets = builtins.pathExists secretsFile;
in
{
  den.aspects.invidious = {
    includes = [
      den.aspects.selfhost
      den.aspects.sops
    ];

    nixos =
      { config, lib, ... }:
      let
        cfg = config.selfhost;
        host = "invidious.${cfg.domain}";
        port = 8084;
        companionPort = 8282;
      in
      {
        selfhost.vhosts.invidious = {
          inherit port;
          extraConfig = lib.optionalString hasSecrets ''
            handle /companion/* {
              reverse_proxy 127.0.0.1:${toString companionPort}
            }
          '';
        };

        services.invidious = {
          enable = true;
          address = "127.0.0.1";
          inherit port;
          database.createLocally = true;

          settings = {
            domain = host;
            external_port = 443;
            https_only = true;
            check_tables = true;
            registration_enabled = false;
            captcha_enabled = false;
          }
          // lib.optionalAttrs hasSecrets {
            invidious_companion = [
              {
                private_url = "http://127.0.0.1:${toString companionPort}/companion";
                public_url = "https://${host}/companion";
              }
            ];
          };
        };

        sops.secrets = lib.mkIf hasSecrets {
          invidious-secrets = {
            sopsFile = secretsFile;
            restartUnits = [ "invidious.service" ];
          };
          invidious-companion-env = {
            sopsFile = secretsFile;
            restartUnits = [ "podman-invidious-companion.service" ];
          };
        };
        systemd.services.invidious.serviceConfig.LoadCredential = lib.mkIf hasSecrets [
          "secrets.json:${config.sops.secrets.invidious-secrets.path}"
        ];
        services.invidious.extraSettingsFile = lib.mkIf hasSecrets "/run/credentials/invidious.service/secrets.json";

        virtualisation.oci-containers = lib.mkIf hasSecrets {
          backend = "podman";
          containers.invidious-companion = {
            image = "quay.io/invidious/invidious-companion:latest";
            ports = [ "127.0.0.1:${toString companionPort}:8282" ];
            environmentFiles = [ config.sops.secrets.invidious-companion-env.path ];
            volumes = [ "/var/lib/invidious-companion:/var/tmp/youtubei.js:rw" ];
          };
        };
        systemd.tmpfiles.rules = lib.mkIf hasSecrets [ "d /var/lib/invidious-companion 0777 root root -" ];
      };
  };
}
