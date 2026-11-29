{ den, ... }:
{
  den.aspects.zik-pc = {
    includes = with den.aspects; [
      # system base
      base
      nh
      home-cleaner
      locale-ru
      networking
      zik-pc-networking
      ssh
      audio
      nvidia
      boot
      home-manager-settings

      # bootloader and desktop
      grub
      wayland # pulls in kde (the HM part of kde is included from the user aspect)

      # network
      throne
      zapret
      dnscrypt
      tailscale
      # zerotier

      # games
      steam
      steam-millennium
      wine
      bottles
      g3m
      fallout2
      heroic
      openmw
      openxray
      vcmi
      vintagestory
      limo
      horizon
      gtk2plus
      gworx

      # applications and services
      qbittorrent
      scrcpy
      spotify
      waydroid
      flatpak
      qemu
      ollama
      nixvim
      standnixpkgs
      server-mode
      # focus
      gmod-server
      # yandex-browser
    ];
  };
}
