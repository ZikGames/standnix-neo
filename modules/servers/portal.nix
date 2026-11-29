{ den, ... }:
{
  den.aspects.portal.includes = [ den.aspects.selfhost ];
  # The home page from config/portal (upstream zip lacked index.php; it is written here).
  # Two domains, one app: .su serves the legacy layout, .ru the modern one.
  # Language follows the visitor's Accept-Language (ru by default), not the domain.
  # Served by the gateway Caddy as ordinary vhosts — never via services.caddy.configFile,
  # which would wipe the selfhost vhosts (pihole included).
  den.aspects.portal.nixos =
    { config, lib, ... }:
    let
      cfg = config.selfhost;
      src = ../../config/portal;
      suDomain = cfg.domain;
      ruDomain = lib.removeSuffix ".su" cfg.domain + ".ru";
      # Both the apexes and www: www.* already has a public A record, and an
      # unknown host would otherwise fall through to an empty 200.
      domains = [
        ruDomain
        suDomain
        "www.${ruDomain}"
        "www.${suDomain}"
      ];

      # Answered with 404: PHP includes, templates, data and repository files.
      hidden = [
        "/import_dates.php"
        "/events_helper.php"
        "/functions.php"
        "/blog.php"
        "/gallery.php"
        "/agents.php"
        "/markdown.php"
        "/site.php"
        "/data/*"
        "/posts/*"
        "/templates/*"
        "/lang/*"
        "/Caddyfile"
        "/README.md"
        "/dates.txt"
        "/dates_en.txt"
      ];

      # Safe for the legacy layout: no framing or script restrictions, which would break
      # the IE-only ActiveX/Active Desktop block and the Active Desktop component.
      securityHeaders = ''
        header {
          Strict-Transport-Security "max-age=31536000"
          X-Content-Type-Options "nosniff"
          Referrer-Policy "strict-origin-when-cross-origin"
          Permissions-Policy "camera=(), microphone=(), geolocation=()"
          Content-Security-Policy "base-uri 'self'; object-src 'none'"
        }
      '';

      # The acme aspect issues one certificate for zkdl.su, zkdl.ru and the
      # wildcards; Caddy reads that file instead of running its own HTTP-01.
      acmeSecretsFile = ../../secrets/rpi5/acme.yaml;
      certDir = config.security.acme.certs.${cfg.domain}.directory;
      tlsLine = lib.optionalString (
        builtins.pathExists acmeSecretsFile && config.security.acme.certs ? ${cfg.domain}
      ) "tls ${certDir}/fullchain.pem ${certDir}/key.pem";
    in
    {
      # The default PHP already has pdo_sqlite, sqlite3, mbstring and calendar.
      services.phpfpm.pools.portal = {
        user = "caddy";
        group = "caddy";
        settings = {
          catch_workers_output = "yes";
          "php_admin_flag[log_errors]" = "on";
          "php_admin_value[error_log]" = "/dev/stderr";

          pm = "dynamic";
          "pm.max_children" = "10";
          "pm.start_servers" = "2";
          "pm.min_spare_servers" = "2";
          "pm.max_spare_servers" = "4";
          "listen.owner" = "caddy";
          "listen.group" = "caddy";
          "listen.mode" = "0660";
        };
      };

      services.caddy.virtualHosts = lib.genAttrs domains (_: {
        extraConfig = ''
          ${tlsLine}
          root * ${src}
          @hidden path ${lib.concatStringsSep " " hidden}
          respond @hidden 404
          ${securityHeaders}
          encode zstd gzip
          file_server
          php_fastcgi unix/${config.services.phpfpm.pools.portal.socket}
        '';
      });

      services.pihole-ftl.settings.dns.hosts = lib.mkAfter (map (d: "${cfg.lanAddress} ${d}") domains);

      # Writable seed of the calendar: the store copy is read-only and PDO opens it RW.
      systemd.tmpfiles.rules = [
        "d /var/lib/portal 0750 caddy caddy -"
        "C /var/lib/portal/calendar.db 0640 caddy caddy - ${src}/data/calendar.db"
      ];
    };
}
