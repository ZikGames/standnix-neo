{
  den.aspects.ytmdesktop.homeManager = { pkgs, ... }: {
    home.packages = with pkgs; [
      ytmdesktop
    ];
  };
}
