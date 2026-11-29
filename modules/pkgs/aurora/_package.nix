{
  lib,
  stdenvNoCC,
  fetchurl,
  buildFHSEnv,
  writeShellScript,
  makeDesktopItem,
}:
let
  version = "1.0.0-rc5";

  binary = stdenvNoCC.mkDerivation {
    pname = "aurora-steam-bin";
    inherit version;
    src = fetchurl {
      url = "https://github.com/mollie2999/Aurora/releases/download/v${version}/Aurora-Linux-x86_64.tar.gz";
      hash = "sha256-iGk3jvt6+xK9lNTd3PIKNWDpijA7ob4I6/mq90tFZ2s=";
    };
    dontFixup = true;
    installPhase = ''
      mkdir -p $out/libexec
      cp -r . $out/libexec/aurora
      chmod +x $out/libexec/aurora/aurora $out/libexec/aurora/steamhost
    '';
  };

  desktopItem = makeDesktopItem {
    name = "aurora";
    desktopName = "Aurora";
    comment = "Native Steam client";
    exec = "aurora";
    icon = "aurora";
    categories = [ "Game" ];
    startupWMClass = "aurora";
  };
in
buildFHSEnv {
  name = "aurora";
  targetPkgs =
    p: with p; [
      zlib
      openssl
      stdenv.cc.cc.lib
      (p.libx11 or p.xorg.libX11)
      (p.libxcursor or p.xorg.libXcursor)
      (p.libxext or p.xorg.libXext)
      (p.libxi or p.xorg.libXi)
      (p.libxrandr or p.xorg.libXrandr)
      (p.libxrender or p.xorg.libXrender)
      libxcb
      libxkbcommon
      wayland
      libGL
      vulkan-loader
      alsa-lib
      libpulseaudio
      udev
      dbus
      fontconfig
      freetype
      gtk3
      ffmpeg
    ];
  runScript = writeShellScript "aurora" ''
    exec ${binary}/libexec/aurora/aurora "$@"
  '';
  extraInstallCommands = ''
    install -Dm644 ${desktopItem}/share/applications/aurora.desktop $out/share/applications/aurora.desktop
    install -Dm644 ${binary}/libexec/aurora/icon-256.png $out/share/icons/hicolor/256x256/apps/aurora.png
  '';
  meta = {
    description = "Native Steam client in Rust (egui) without Chromium";
    homepage = "https://github.com/mollie2999/Aurora";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "aurora";
  };
}
