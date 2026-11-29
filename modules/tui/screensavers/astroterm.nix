{
  den.aspects.astroterm.homeManager =
    { pkgs, ... }:
    {
      home.packages = [
        pkgs.astroterm
      ];
    };
}
