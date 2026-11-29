{ den, inputs, ... }:
{
  flake-file.inputs.zapret-discord-youtube.url = "github:kartavkun/zapret-discord-youtube";
  den.aspects.zapret-discord-youtube = {
    includes = [ den.aspects.dnscrypt ];
    nixos =
      { ... }:
      {
        imports = [ inputs.zapret-discord-youtube.nixosModules.withTestTools ];

        services.zapret-discord-youtube = {
          enable = true;
          configName = "general(ALT)";

          gameFilter = "all";

          listGeneral = [
            "nixos.org"
            "cache.nixos.org"
            "channels.nixos.org"
          ];

          listExclude = [
            "ubisoft.com"
            "origin.com"
          ];

        };
      };
  };
}
