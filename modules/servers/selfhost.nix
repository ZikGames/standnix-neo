{
  den.aspects.selfhost.nixos.imports = [
    (
      { config, lib, ... }:
      let
        cfg = config.selfhost;
        # Shared with the acme aspect: only switch Caddy to the managed
        # certificate when the reg.ru credentials actually exist.
        acmeSecretsFile = ../../secrets/rpi5/acme.yaml;
      in
      {
        key = "standnix/selfhost";

        options.selfhost = {
          domain = lib.mkOption {
            type = lib.types.str;
            default = "zkdl.su";
            description = "Base domain: applications get addresses of the form <name>.<domain>.";
          };
          lanInterface = lib.mkOption {
            type = lib.types.str;
            default = "eth0";
            description = "Home network interface: ports are opened only on it.";
          };
          lanAddress = lib.mkOption {
            type = lib.types.str;
            default = "192.168.1.1";
            description = "Gateway address on the home network.";
          };
          tlsInternal = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = ''
              Issue certificates with Caddy's internal CA (`tls internal`) instead of ACME.
              Needed if the gateway's ports 80/443 are not reachable from the internet.
            '';
          };
          vhosts = lib.mkOption {
            default = { };
            description = "Applications behind the reverse proxy.";
            type = lib.types.attrsOf (
              lib.types.submodule {
                options = {
                  port = lib.mkOption {
                    type = lib.types.port;
                    description = "Application port on 127.0.0.1.";
                  };
                  extraConfig = lib.mkOption {
                    type = lib.types.lines;
                    default = "";
                    description = "Additional Caddy directives, they go before reverse_proxy.";
                  };
                };
              }
            );
          };
        };

        config = lib.mkIf (cfg.vhosts != { }) {
          services.caddy = {
            enable = true;
            virtualHosts = lib.mapAttrs' (
              name: v:
              lib.nameValuePair "${name}.${cfg.domain}" {
                extraConfig = ''
                  ${
                    if cfg.tlsInternal then
                      "tls internal"
                    else if builtins.pathExists acmeSecretsFile && config.security.acme.certs ? ${cfg.domain} then
                      "tls ${config.security.acme.certs.${cfg.domain}.directory}/fullchain.pem ${
                        config.security.acme.certs.${cfg.domain}.directory
                      }/key.pem"
                    else
                      ""
                  }
                  ${v.extraConfig}
                  reverse_proxy 127.0.0.1:${toString v.port}
                '';
              }
            ) cfg.vhosts;
          };

          networking.firewall.interfaces.${cfg.lanInterface}.allowedTCPPorts = [
            80
            443
          ];
        };
      }
    )
  ];
}
