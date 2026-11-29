{
  # The AppImage release, not the AVX2 build (`linux-x64-v3`): the FX-6300
  # has no AVX2. The binary is wrapped so it runs without FUSE; the desktop
  # file and icon come from the AppImage itself.
  den.aspects.lumtub.homeManager =
    { pkgs, ... }:
    {
      home.packages = [
        (pkgs.appimageTools.wrapType2 (finalAttrs: {
          pname = "lumtub";
          version = "0.2.57-3b6d21d";
          src = pkgs.fetchurl {
            url = "https://github.com/0x696c757a696f/lumtub/releases/download/v${finalAttrs.version}/Lumtub_${finalAttrs.version}_linux-x64.AppImage";
            hash = "sha256-9GV7TsZEZQsMdedmmfxjjqxYOBQLXR3DFnO/2PS3vIE=";
          };
          extraInstallCommands = ''
            install -Dm444 ${finalAttrs.contents}/io.github.lumtub.lumtub.desktop \
              $out/share/applications/io.github.lumtub.lumtub.desktop
            install -Dm444 ${finalAttrs.contents}/usr/share/icons/hicolor/256x256/apps/io.github.lumtub.lumtub.png \
              $out/share/icons/hicolor/256x256/apps/io.github.lumtub.lumtub.png
          '';
          # The bundle carries its own GTK stack but not these. Without them the
          # wrapper dies at start with "libepoxy.so.0: cannot open shared object file".
          extraPkgs =
            p: with p; [
              libepoxy
              sndio
              libva
              libXpresent
            ];
          meta = {
            description = "YouTube client with mpv playback, local recommendations, bilingual subtitles and live danmaku";
            homepage = "https://github.com/0x696c757a696f/lumtub";
            license = pkgs.lib.licenses.agpl3Plus;
            sourceProvenance = [ pkgs.lib.sourceTypes.binaryNativeCode ];
            platforms = [ "x86_64-linux" ];
            mainProgram = "lumtub";
          };
        }))
      ];
    };
}
