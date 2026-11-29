{
  inputs,
  ...
}:
{
  flake-file.inputs.plasma-manager = {
    url = "github:nix-community/plasma-manager";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.home-manager.follows = "home-manager";
  };
  den.aspects.kde = {
    nixos = { pkgs, lib, ... }: {

      services.desktopManager.plasma6.enable = true;
      services.displayManager.plasma-login-manager = {
        enable = true;
      };
      programs.kdeconnect.enable = true;
      environment.systemPackages = with pkgs; [
        kdotool
      ];
      programs.firefox.nativeMessagingHosts.packages = [ pkgs.kdePackages.plasma-browser-integration ];
      xdg.portal.config.common.default = lib.mkForce "KDE";

      environment.plasma6.excludePackages = with pkgs.kdePackages; [
        okular
      ];
    };
    homeManager = { pkgs, lib, ... }: {
      imports = [ inputs.plasma-manager.homeModules.plasma-manager ];

      home.activation.syncPlasmaIsolatedConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        root="$HOME/.local/data/wayland/config"
        mkdir -p "$root"
        for name in kdeglobals kscreenlockerrc ksplashrc kwinrc; do
          if [ -e "$HOME/.config/$name" ]; then
            cp -Lf "$HOME/.config/$name" "$root/$name"
          fi
        done
      '';

      standnix.keep = [
        ".config/KDE"
        ".config/kde.org"
        ".config/kdeglobals"
        ".config/kaccessrc"
        ".config/kactivitymanagerdrc"
        ".config/kactivitymanagerd-statsrc"
        ".config/kcmfonts"
        ".config/kcminputrc"
        ".config/kdedefaults"
        ".config/kdeconnect"
        ".config/kgamma5"
        ".config/kglobalshortcutsrc"
        ".config/khotkeysrc"
        ".config/klipperrc"
        ".config/kmixrc"
        ".config/konsolerc"
        ".config/kscreenlockerrc"
        ".config/kscreenrc"
        ".config/ksmserverrc"
        ".config/ksplashrc"
        ".config/kwalletrc"
        ".config/kwinrc"
        ".config/kwinoutputconfig.json"
        ".config/kwinrulesrc"
        ".config/kxkbrc"
        ".config/plasma-org.kde.plasma.desktop-appletsrc"
        ".config/plasma-workspace"
        ".config/plasmarc"
        ".config/plasmashellrc"
        ".config/powerdevilrc"
        ".config/powermanagementprofilesrc"
        ".config/xdg-desktop-portal-kderc"
        ".local/share/plasma"
        ".local/share/kwin"
        ".local/share/kscreen"
        ".local/share/kactivitymanagerd"
        ".local/share/kded6"
        ".local/share/knotifications6"
        ".local/share/kxmlgui5"
        ".local/share/aurorae"
        ".local/share/color-schemes"
        ".local/share/plasma-systemmonitor"
        ".local/state/kwin"
        ".local/state/plasma"
        ".local/state/kscreen"
        ".local/state/kactivitymanagerd"
        ".local/state/kded6"
      ];

      home.packages = with pkgs; [
        qogir-kde
        qogir-theme
        qogir-icon-theme
        chicago95
      ];
      programs.plasma = {
        enable = true;

        workspace.cursor.theme = "Qogir-Dark";

        configFile = {
          kdeglobals.General.AccentColor = "146,110,228";
          kdeglobals.General.LastUsedCustomAccentColor = "146,110,228";
          kdeglobals.KDE.DefaultDarkLookAndFeel = "com.github.vinceliuice.Qogir-dark";
          kdeglobals.KDE.DefaultLightLookAndFeel = "com.github.vinceliuice.Qogir-light";

          kscreenlockerrc.Greeter.WallpaperPlugin = "org.kde.color";
          kscreenlockerrc."Greeter/Wallpaper/org.kde.color/General".Color = "3,20,32";

          ksplashrc.KSplash.Theme = "com.github.vinceliuice.Qogir";

          kwinrc.NightColor.Active = true;
          kwinrc."org.kde.kdecoration2".BorderSizeAuto = false;
          kwinrc."org.kde.kdecoration2".theme = "kwin4_decoration_qml_plastik";
        };
      };

    };
  };
}
