{ den, ... }:
{
  # Desktop part of user zik. Den picks it up only on zik-pc:
  # the name `zik@zik-pc` means user zik on host zik-pc.
  den.aspects."zik@zik-pc" = {
    includes = with den.aspects; [
      home-cleaner
      zik-tools
      prismlauncher
      keepassxc
      firefox
      nixcord
      kde
      thunderbird
      freetube
      lumtub
      vlc
      koreader
      ytmdesktop
      zed
      figura-docs
      opencode
      desktop-niko
      syncthing
      wallpapers
    ];

    nixos =
      { config, ... }:
      {
        # The address of the git identity is a secret: it never reaches the
        # store, only the rendered file under /run/secrets, which git reads
        # through `includes`. The key is `git-email` in secrets/zik-pc.yaml.
        sops.secrets.git-email = {
          sopsFile = ../../secrets/zik-pc.yaml;
          key = "git-email";
        };
        sops.templates.git-email = {
          content = ''
            [user]
            	email = ${config.sops.placeholder.git-email}
          '';
          owner = "zik";
        };

        # jj does not read git config, so it gets its own rendered TOML,
        # from the same secret.
        sops.templates.jj-config = {
          content = ''
            [user]
            name = "Zik1213"
            email = "${config.sops.placeholder.git-email}"
          '';
          owner = "zik";
        };
      };

    homeManager =
      { config, pkgs, ... }:
      {
        home = {
          username = "zik";
          homeDirectory = "/home/zik";
        };
        systemd.user.startServices = "sd-switch";

        # Symlinked out of the store, so the address stays a secret.
        home.file.".config/jj/config.toml".source =
          config.lib.file.mkOutOfStoreSymlink "/run/secrets/rendered/jj-config";

        programs.git = {
          enable = true;
          includes = [ { path = "/run/secrets/rendered/git-email"; } ];
          settings = {
            credential.helper = "keepassxc";
            user.name = "Zik1213";
          };
        };

        programs.mangohud.enable = true;
        home.packages = with pkgs; [
          steam-run
        ];
      };
  };
}
