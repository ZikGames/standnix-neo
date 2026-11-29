{
  flake-file.inputs.wrappers.url = "github:lassulus/wrappers";
  den.aspects.vintagestory.nixos =
    { config, pkgs, ... }:
    let
      vintagestory = pkgs.buildFHSEnv {
        name = "vintagestory";
        targetPkgs =
          pkgs: with pkgs; [
            dotnetCorePackages.runtime_10_0
            icu
            openssl
            zlib
            lttng-ust
            gtk3
            gdk-pixbuf
            glib
            pango
            cairo
            atk
            gsettings-desktop-schemas
            hicolor-icon-theme
            libx11
            libxcursor
            libxi
            libxrandr
            libxext
            libxrender
            libxfixes
            libxinerama
            libxscrnsaver
            libxcb
            libGL
            libglvnd
            mesa
            vulkan-loader
            openal
            alsa-lib
            pulseaudio
            pipewire
            fontconfig
            freetype
            dejavu_fonts
            libGLU
            libpulseaudio
            libxkbcommon
            curl
            libcap
          ];
        multiPkgs =
          pkgs: with pkgs; [
            udev
            alsa-lib
          ];
        runScript = pkgs.writeShellScript "run-vintagestory" ''
          cd ${config.standnix.homeDir}/games/vintagestory
          export FONTCONFIG_FILE="$PWD/fonts.conf"
          exec ./PlayVintageStory "$@"
        '';
      };
    in
    {
      environment.systemPackages = [ vintagestory ];
    };
}
