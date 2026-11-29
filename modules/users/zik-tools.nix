{
  ...
}:
{
  # Programs that used to be run one-off via `nix run nixpkgs#...`
  # or `nix-shell -p ...`. The set is based on shell history (November 2026).
  den.aspects.zik-tools.homeManager =
    {
      lib,
      osConfig,
      pkgs,
      ...
    }:
    let
      focus = osConfig.focus.enable or false;
    in
    {
      home.packages =
        with pkgs;
        [
          # small CLI utilities
          btop
          cmatrix
          fclones
          fastfetch
          htop
          ncdu
          nmap
          pciutils
          smartmontools
          sops
          sqlite
          tmux
          tree
          unzip
          vulkan-tools
          zip

          # vim-like TUIs
          lazygit
          tig
          yazi
          # version control
          jujutsu
          # previews and search for yazi
          fd
          ffmpeg
          ffmpegthumbnailer
          file
          fzf
          imagemagick
          jq
          p7zip
          poppler
          ripgrep
          zoxide

          # applications
          gparted

          # games
          deadlock-mod-manager
          srb2

          #java
          openjdk25_headless
        ]
        ++ lib.optional (!focus) telegram-desktop;
    };
}
