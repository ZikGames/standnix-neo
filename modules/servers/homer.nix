{ den, ... }:
{
  den.aspects.homer = {
    includes = [ den.aspects.selfhost ];

    nixos =
      {
        config,
        lib,
        ...
      }:
      let
        cfg = config.selfhost;

        known = {
          syncthing = {
            name = "Syncthing";
            subtitle = "Synchronization";
            icon = "fas fa-sync";
          };
          jellyfin = {
            name = "Jellyfin";
            subtitle = "Media library";
            icon = "fas fa-film";
          };
          pihole = {
            name = "Pi-hole";
            subtitle = "DNS and ad blocking";
            icon = "fas fa-shield-alt";
          };
          redlib = {
            name = "Redlib";
            subtitle = "Reddit";
            icon = "fab fa-reddit";
          };
          nitter = {
            name = "Nitter";
            subtitle = "Twitter";
            icon = "fab fa-twitter";
          };
          invidious = {
            name = "Invidious";
            subtitle = "YouTube";
            icon = "fab fa-youtube";
          };
          skylib = {
            name = "Skylib";
            subtitle = "Bluesky";
            icon = "fas fa-cloud";
          };
        };

        items = lib.mapAttrsToList (
          id: meta:
          meta
          // {
            url = "https://${id}.${cfg.domain}";
            target = "_blank";
          }
        ) (lib.filterAttrs (id: _: cfg.vhosts ? ${id}) known);
      in
      {
        selfhost.vhosts = lib.mkMerge [
          (lib.mkIf config.services.syncthing.enable {
            syncthing = {
              port = 8384;
              extraConfig = "request_header Host 127.0.0.1:8384";
            };
          })
          (lib.mkIf config.services.jellyfin.enable {
            jellyfin.port = 8096;
          })
        ];

        # In nixpkgs homer is a static site: no daemon, no port. Caddy serves it
        # directly, otherwise the vhost would proxy to nothing.
        services.homer = {
          enable = true;
          virtualHost = {
            caddy.enable = true;
            domain = "home.${cfg.domain}";
          };
          settings = {
            title = "zik-rpi5";
            subtitle = "Home gateway";
            header = true;
            footer = false;
            columns = "auto";
            connectivityCheck = false;
            defaults = {
              layout = "columns";
              colorTheme = "auto";
            };
            services = lib.optional (items != [ ]) {
              name = "Services";
              icon = "fas fa-server";
              inherit items;
            };
          };
        };
      };
  };
}
