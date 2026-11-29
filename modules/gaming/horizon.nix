{ inputs, ... }:

{
  flake-file.inputs.horizon.url = "github:horizon-rust/horizon";

  den.aspects.horizon.nixos = { pkgs, ... }: {
    environment.systemPackages = [
      inputs.horizon.packages.${pkgs.stdenv.hostPlatform.system}.horizon-launcher
    ];
  };
}
