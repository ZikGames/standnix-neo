{ self, inputs, ... }:
{
  flake-file.inputs.millennium.url = "github:SteamClientHomebrew/Millennium?dir=packages/nix";

  den.aspects.steam-millennium.nixos =
    { pkgs, ... }:
    {
      nixpkgs.overlays = [
        inputs.millennium.overlays.default
        self.overlays.default
        (final: prev: {
          millennium = prev.millennium.override {
            bun = final.bun-baseline;
          };
        })
      ];

      programs.steam.package = pkgs.millennium-steam;
    };
}
