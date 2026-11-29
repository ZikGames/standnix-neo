{ inputs, ... }:
{
  flake-file.inputs.gworx = {
    url = "github:Pika-Software/gworx";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.gworx.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        inputs.gworx.packages.${pkgs.stdenv.hostPlatform.system}.gworx
        pkgs.steamcmd
        pkgs.steam-run
      ];
    };
}
