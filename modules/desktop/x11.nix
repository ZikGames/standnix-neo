{ den, ... }:
{
  den.aspects.x11 = {
    includes = [
      den.aspects.windowmaker
    ];
    nixos =
      { pkgs, ... }:
      let
        sessionScript = pkgs.writeShellScript "windowmaker-isolated" ''
          export XDG_CONFIG_HOME="$HOME/.local/data/x11/config"
          export XDG_CACHE_HOME="$HOME/.local/data/x11/cache"
          export XDG_STATE_HOME="$HOME/.local/data/x11/state"
          export GNUSTEP_USER_ROOT="$XDG_CONFIG_HOME/GNUstep"
          mkdir -p "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME" "$GNUSTEP_USER_ROOT"
          exec ${pkgs.windowmaker}/bin/wmaker "$@"
        '';
        sessionPackage =
          pkgs.runCommand "windowmaker-isolated-session"
            {
              passthru.providedSessions = [ "windowmaker-isolated" ];
            }
            ''
              mkdir -p $out/share/xsessions
              cat > $out/share/xsessions/windowmaker-isolated.desktop <<EOF
              [Desktop Entry]
              Exec=${sessionScript}
              TryExec=${sessionScript}
              Name=WindowMaker (isolated)
              Comment=WindowMaker with XDG config/cache/state in ~/.local/data/x11
              EOF
            '';
      in
      {
        services.xserver = {
          enable = true;
          xkb.layout = "us,ru";
          xkb.options = "grp:shift_alt_toggle";
        };
        services.displayManager.sessionPackages = [ sessionPackage ];
      };
  };
}
