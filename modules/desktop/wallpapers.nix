{ lib, ... }:
let
  wallpaperDir = ../../config/wallpapers;
  wallpapers = builtins.attrNames (
    lib.filterAttrs (_name: type: type == "regular") (builtins.readDir wallpaperDir)
  );
in
{
  den.aspects.wallpapers.homeManager = { ... }: {
    xdg.dataFile = lib.listToAttrs (
      map (name: {
        name = "wallpapers/${name}";
        value.source = wallpaperDir + "/${name}";
      }) wallpapers
    );
  };
}
