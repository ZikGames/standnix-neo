{
  den.aspects.chess-tui.homeManager = { pkgs, ... }: {
    home.packages = [
      pkgs.chess-tui
    ];
  };
}
