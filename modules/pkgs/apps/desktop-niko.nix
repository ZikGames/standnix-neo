{
  den.aspects.desktop-niko.homeManager =
    { pkgs, ... }:
    let
      version = "5.0.4";

      binary = pkgs.stdenvNoCC.mkDerivation {
        pname = "desktop-niko-bin";
        inherit version;
        src = pkgs.fetchurl {
          url = "https://github.com/Issac8658/DesktopNiko/releases/download/v${version}/DesktopNiko_v5.x86_64";
          sha256 = "33c5e60eb728b5711d6b79bf7d1c2fd57beced8ca4562b8faa3a5c802640c31f";
        };
        dontUnpack = true;
        dontFixup = true;
        installPhase = ''
          install -Dm755 $src $out/libexec/DesktopNiko
        '';
      };

      icon = pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/Issac8658/DesktopNiko/v${version}/icon.png";
        sha256 = "22f2fa3259a387a66152ddd43c3ee999c6167b610eb2f233491f368cd8d406f7";
      };

      niko = pkgs.buildFHSEnv {
        name = "desktop-niko";
        targetPkgs =
          p: with p; [
            zlib
            openssl
            stdenv.cc.cc.lib
            (p.libx11 or p.xorg.libX11)
            (p.libxcursor or p.xorg.libXcursor)
            (p.libxext or p.xorg.libXext)
            (p.libxi or p.xorg.libXi)
            (p.libxinerama or p.xorg.libXinerama)
            (p.libxrandr or p.xorg.libXrandr)
            (p.libxrender or p.xorg.libXrender)
            libxkbcommon
            wayland
            libdecor
            libGL
            vulkan-loader
            alsa-lib
            libpulseaudio
            udev
            dbus
            fontconfig
            freetype
          ];
        runScript = pkgs.writeShellScript "desktop-niko" ''
          # without ICU the .NET runtime will crash, and Niko doesn't need locales
          export DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1
          exec ${binary}/libexec/DesktopNiko --display-driver "''${DESKTOP_NIKO_DISPLAY_DRIVER:-x11}" "$@"
        '';
      };
    in
    {
      home.packages = [ niko ];

      xdg.desktopEntries.desktop-niko = {
        name = "Desktop Niko";
        comment = "Niko on your desktop!";
        exec = "desktop-niko";
        icon = "${icon}";
        categories = [
          "Game"
          "Utility"
        ];
        terminal = false;
      };
    };
}
