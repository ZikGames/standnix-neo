{
  den,
  ...
}:
let
  # reg.ru API credentials, one sops key per value:
  #   regru-username: <account name>
  #   regru-password: <API password>
  # Without the file nothing changes: Caddy keeps doing its own HTTP-01.
  secretsFile = ../../secrets/rpi5/acme.yaml;
  hasSecrets = builtins.pathExists secretsFile;

  domainName = "zkdl.su";
in
{
  den.aspects.acme = {
    includes = [ den.aspects.sops ];

    nixos =
      {
        config,
        lib,
        ...
      }:
      {
        sops.secrets = lib.mkIf hasSecrets {
          acme-regru-username = {
            sopsFile = secretsFile;
            key = "regru-username";
          };
          acme-regru-password = {
            sopsFile = secretsFile;
            key = "regru-password";
          };
        };

        security.acme = {
          acceptTerms = true;
          # A role address, not a personal one: the ACME module writes it into
          # the service script, so it is visible in the store either way.
          defaults.email = "admin@zkdl.su";
          # Nothing is requested until the sops file exists; before that Caddy
          # keeps using its own HTTP-01 certificates.
          certs = lib.mkIf hasSecrets {
            ${domainName} = {
              # DNS-01 through reg.ru (lego provider "regru"): one certificate
              # for both domains and their wildcards, no dependency on port 80.
              dnsProvider = "regru";
              # reg.ru publishes the TXT after ~6 min, longer than lego's
              # default two-minute check. Global flag, so not in RunFlags.
              # See docs/acme.md.
              dnsPropagationCheck = true;
              extraLegoFlags = [ "--dns.propagation-wait=10m" ];
              credentialFiles = {
                REGRU_USERNAME_FILE = config.sops.secrets.acme-regru-username.path;
                REGRU_PASSWORD_FILE = config.sops.secrets.acme-regru-password.path;
              };
              extraDomainNames = [
                "zkdl.ru"
                "*.zkdl.su"
                "*.zkdl.ru"
              ];
              # Caddy reads fullchain.pem/key.pem; its user is caddy.
              group = "caddy";
              reloadServices = [ "caddy.service" ];
            };
          };
        };

        # Caddy should come up after the certificate, when there is one.
        systemd.services.caddy.after = lib.mkIf hasSecrets [ "acme-${domainName}.service" ];
      };
  };
}
