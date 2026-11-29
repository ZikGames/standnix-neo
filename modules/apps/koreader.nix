{
  den.aspects.koreader.homeManager = { pkgs, ... }: {
    home.packages = with pkgs; [
      koreader
    ];
  };
}
