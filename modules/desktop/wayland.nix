{ den, ... }:
{
  den.aspects.wayland = {
    includes = [
      den.aspects.kde
    ];
    nixos =
      { pkgs, lib, ... }:
      let
        sessionScript = pkgs.writeShellScript "plasma-wayland-isolated" ''
          export XDG_CONFIG_HOME="$HOME/.local/data/wayland/config"
          export XDG_CACHE_HOME="$HOME/.local/data/wayland/cache"
          export XDG_STATE_HOME="$HOME/.local/data/wayland/state"
          mkdir -p "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME"
          if [ ! -e "$XDG_CONFIG_HOME/.seeded" ]; then
            for name in KDE kde.org kdeglobals kaccessrc kactivitymanagerdrc kactivitymanagerd-statsrc kcmfonts kcminputrc kdedefaults kdeconnect kgamma5 kglobalshortcutsrc khotkeysrc klipperrc kmixrc konsolerc kscreenlockerrc kscreenrc ksmserverrc ksplashrc kwalletrc kwinrc kwinoutputconfig.json kwinrulesrc kxkbrc plasma-org.kde.plasma.desktop-appletsrc plasma-workspace plasmarc plasmashellrc powerdevilrc powermanagementprofilesrc xdg-desktop-portal-kderc; do
              [ -e "$HOME/.config/$name" ] || continue
              [ -e "$XDG_CONFIG_HOME/$name" ] && continue
              cp -a "$HOME/.config/$name" "$XDG_CONFIG_HOME/$name" 2>/dev/null || true
            done
            : > "$XDG_CONFIG_HOME/.seeded"
          fi
          exec ${pkgs.kdePackages.plasma-workspace}/libexec/plasma-dbus-run-session-if-needed ${pkgs.kdePackages.plasma-workspace}/bin/startplasma-wayland "$@"
        '';
        sessionPackage =
          pkgs.runCommand "plasma-wayland-isolated-session"
            {
              passthru.providedSessions = [ "plasma-isolated" ];
            }
            ''
              mkdir -p $out/share/wayland-sessions
              cat > $out/share/wayland-sessions/plasma-isolated.desktop <<EOF
              [Desktop Entry]
              Exec=${sessionScript}
              TryExec=${sessionScript}
              DesktopNames=KDE
              Name=Plasma (Wayland, isolated)
              Comment=Plasma with XDG config/cache/state in ~/.local/data/wayland
              EOF
            '';
      in
      {
        services.displayManager.sessionPackages = [ sessionPackage ];
        services.displayManager.defaultSession = lib.mkForce "plasma-isolated";

        services.orca.enable = lib.mkForce false;
        services.speechd.enable = false;

        environment.sessionVariables = {
          MOZ_ENABLE_WAYLAND = "1";
          NIXOS_OZONE_WL = "1";
          LD_LIBRARY_PATH = "${pkgs.chromium}/lib";
        };

        services.dbus.enable = true;
        xdg.portal = {
          enable = true;
          extraPortals = with pkgs; [
            xdg-desktop-portal
            xdg-desktop-portal-wlr
            xdg-desktop-portal-gtk
            kdePackages.xdg-desktop-portal-kde
          ];
        };
        xdg.portal.config.common.default = "*";

        environment.systemPackages = with pkgs; [
          wayland-utils
          xwayland
          xwayland-satellite
        ];
      };
  };
}
