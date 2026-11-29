{
  flake-file.inputs.balatroTUI = {
    url = "github:Passeriform/balatroTUI";
  };
  den.aspects.balatroTUI.homeManager = { pkgs, ... }: {
    home.packages = with pkgs; [ balatroTUI ];
  };
}
