{ den, ... }:
let
  secretsFile = ../../../secrets/rpi5/mihomo.yaml;
  hasSecrets = builtins.pathExists secretsFile;

  authFile = ../../../secrets/rpi5/mihomo-auth.yaml;
  hasAuth = builtins.pathExists authFile;
in
{
  den.aspects.mihomo = {
    includes = [ den.aspects.sops ];

    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        geoipMetadb = pkgs.fetchurl {
          url = "https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/geoip.metadb";
          hash = "sha256-zLdeaOEYGNU+uO1C7wbip9VgR9QdW9TAOXRyuxQVNCA=";
        };
      in
      {
        services.mihomo = {
          enable = true;
          tunMode = true;
          configFile = if hasAuth then config.sops.templates."mihomo.yaml".path else ./mihomo.yaml;
          # Prebuilt static bundle instead of pkgs.metacubexd: its npm toolchain
          # (cargo/rustc) is a cache miss on aarch64 and builds rustc from source
          # on the Pi. The release tarball is the same version, files at root.
          webui =
            pkgs.runCommand "metacubexd-1.245.1-dist"
              {
                src = pkgs.fetchurl {
                  url = "https://github.com/MetaCubeX/metacubexd/releases/download/v1.245.1/compressed-dist.tgz";
                  hash = "sha256-sBI4EW2sXph+b+SZ/6g06VIdpjo/zVn/qFl0DCqNiG4=";
                };
              }
              ''
                mkdir -p $out
                tar xf $src -C $out
              '';
        };

        sops.secrets = lib.mkMerge [
          (lib.mkIf hasSecrets {
            mihomo-proxies = {
              sopsFile = secretsFile;
              restartUnits = [ "mihomo.service" ];
            };
          })
          (lib.mkIf hasAuth {
            mihomo-auth.sopsFile = authFile;
            mihomo-api-secret.sopsFile = authFile;
          })
        ];

        sops.templates = lib.mkIf hasAuth {
          "mihomo.yaml" = {
            restartUnits = [ "mihomo.service" ];
            content = builtins.readFile ./mihomo.yaml + ''

              secret: "${config.sops.placeholder.mihomo-api-secret}"
              authentication:
                - "${config.sops.placeholder.mihomo-auth}"
              skip-auth-prefixes:
              - 192.168.1.0/24
              - 127.0.0.1/32
            '';
          };
        };

        systemd.services.mihomo = {
          serviceConfig.LoadCredential = lib.mkIf hasSecrets [
            "secret.yaml:${config.sops.secrets.mihomo-proxies.path}"
          ];
          preStart = ''
            install -Dm644 ${geoipMetadb} /var/lib/private/mihomo/geoip.metadb
          ''
          + lib.optionalString hasSecrets ''
            install -Dm600 "$CREDENTIALS_DIRECTORY/secret.yaml" /var/lib/private/mihomo/secret.yaml
          '';
        };
      };
  };
}
