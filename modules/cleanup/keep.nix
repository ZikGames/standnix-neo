{
  den.aspects =
    let
      electronCaches =
        base:
        map (n: "${base}/${n}") [
          "Cache"
          "Code Cache"
          "GPUCache"
          "DawnGraphiteCache"
          "DawnWebGPUCache"
          "GrShaderCache"
        ];
      hm = keep: drop: { homeManager.standnix = { inherit keep drop; }; };
      sys = keep: drop: { nixos.standnix.homeCleaner = { inherit keep drop; }; };
    in
    {
      firefox = hm [ ".config/mozilla" ] [ ];
      thunderbird = hm [ ".thunderbird" ] [ ];
      keepassxc = hm [ ".config/keepassxc" ] [ ];
      nixcord = hm [ ".config/equibop" ] (electronCaches ".config/equibop");
      prismlauncher = hm [ ".local/share/PrismLauncher" ] [ ".local/share/PrismLauncher/cache" ];
      syncthing =
        hm
          [
            ".local/state/syncthing"
            ".config/syncthing"
          ]
          [ ];
      zed =
        hm
          [
            ".config/zed"
            ".local/share/zed"
          ]
          [ ];
      freetube = hm [ ".config/FreeTube" ] [ ];
      lumtub =
        hm
          [
            ".local/share/lumtub"
            ".config/lumtub"
          ]
          [ ];
      ytmdesktop = hm [ ".config/YouTube Music Desktop App" ] (
        electronCaches ".config/YouTube Music Desktop App"
      );
      vlc = hm [ ".config/vlc" ] [ ];
      koreader = hm [ ".config/koreader" ] [ ];
      dsh =
        hm
          [
            ".dsh"
            ".dsh.zip"
            ".local/share/dsh"
          ]
          [ ".local/share/dsh/npm-cache" ];
      desktop-niko = hm [ ".local/share/DesktopNiko" ] [ ];
      opencode =
        hm
          [
            ".config/opencode"
            ".local/share/opencode"
            ".local/state/opencode"
            ".cache/opencode"
          ]
          [ ];
      aseprite = hm [ ".config/aseprite" ] [ ];
      g3mstudio =
        hm
          [
            ".config/G3MStudio"
            ".local/share/G3MStudio"
          ]
          [ ];
      deltahub = hm [ ".local/share/DELTAHUB" ] [ ];
      krita =
        hm
          [
            ".config/kritarc"
            ".config/kritadisplayrc"
            ".local/share/krita"
            ".local/share/krita.log"
            ".local/share/krita-sysinfo.log"
          ]
          [ ];
      akonadi =
        hm
          [
            ".config/akonadi"
            ".config/akonadiconsolerc"
            ".local/share/akonadi"
            ".local/state/akonadiconsolestaterc"
          ]
          [ ];
      icons =
        hm
          [
            ".icons"
            ".local/share/icons"
          ]
          [ ];
      trash = hm [ ".local/share/Trash" ] [ ];
      dotnet = hm [ ".net" ] [ ];
      npm = hm [ ".npm" ] [ ];

      steam =
        sys
          [
            ".local/share/Steam"
            ".steam"
            ".klei"
            ".microlandia"
            ".local/share/Terraria"
            ".local/share/Tabletop Simulator"
            ".zombie_buddy"
          ]
          [
            ".local/share/Steam/logs"
            ".local/share/Steam/dumps"
            ".local/share/Steam/config/htmlcache"
            ".local/share/Steam/steamapps/temp"
            ".local/share/Steam/steamapps/corrupt"
          ];
      bottles =
        sys
          [ ".local/share/bottles" ]
          [
            ".local/share/bottles/temp"
            ".local/share/bottles/templates"
          ];
      wine = sys [ ".wine" ] [ ];
      standnixpkgs = sys [ ".local/share/casual-pre-loader" ] [ ];
      g3m = sys [ ".local/share/G3M" ] [ ];
      fallout2 = sys [ ".local/share/fallout2-ce" ] [ ];
      vcmi =
        sys
          [
            ".local/share/vcmi"
            ".config/vcmi"
          ]
          [ ];
      openmw =
        sys
          [
            ".config/openmw"
            ".local/share/openmw"
          ]
          [ ];
      openxray = sys [ ".local/share/GSC Game World" ] [ ];
      vintagestory = sys [ ".config/VintagestoryData" ] [ ];
      heroic = sys [ ".config/heroic" ] [ ];
      hydralauncher = sys [ ".config/hydralauncher" ] [ ];
      horizon =
        sys
          [
            ".local/share/horizon-launcher"
            ".config/horizon-launcher-location"
          ]
          [ ];
      ss14 = sys [ ".local/share/Space Station 14" ] [ ];
      openra = sys [ ".config/openra" ] [ ];
      unity3d = sys [ ".config/unity3d" ] [ ];
      spotify = sys [ ".config/spotify" ] [ ];
      waydroid = sys [ ".local/share/waydroid" ] [ ];
      qbittorrent =
        sys
          [
            ".config/qBittorrent"
            ".local/share/qBittorrent"
          ]
          [ ];
      flatpak =
        sys
          [
            ".var/app/org.vinegarhq.Sober"
            ".var/app/org.vinegarhq.Vinegar"
            ".var/app/net.blockbench.Blockbench"
          ]
          [ ];
    };
}
