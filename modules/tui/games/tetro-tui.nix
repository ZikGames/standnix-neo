{
  flake-file.inputs.tetrotui = {
    url = "github:Strophox/tetro-tui";
  };
  den.aspects.tetro.homeManager = { pkgs, ... }: {
    home.packages = with pkgs; [ tetrotui ];
  };
}
