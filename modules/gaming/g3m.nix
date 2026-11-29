{ inputs, ... }:
{
  flake-file.inputs = {
    g3m.url = "github:ZikGames/G3M/python-nix";
  };
  den.aspects.g3m.nixos = { pkgs, ... }: {
    imports = [ inputs.g3m.nixosModules.default ];
    programs.g3m = {
      enable = true;
      package = inputs.g3m.packages.${pkgs.stdenv.hostPlatform.system}.g3m;
    };
  };
}
