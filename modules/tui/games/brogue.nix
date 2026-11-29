{
  den.aspects.brogue-ce.homeManager = { pkgs, ... }: {
    home.packages = [
      pkgs.brogue-ce
    ];
  };
}
