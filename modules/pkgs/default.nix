{ self, ... }:
{
  perSystem = { config, pkgs, ... }: {
    devShells.default = pkgs.mkShell {
      inputsFrom = [ config.pre-commit.devShell ];
    };
  };

  den.aspects.standnixpkgs.nixos = { pkgs, ... }: {
    environment.systemPackages = [
      self.packages.${pkgs.stdenv.hostPlatform.system}.deltarune
      self.packages.${pkgs.stdenv.hostPlatform.system}.casual-pre-loader
      self.packages.${pkgs.stdenv.hostPlatform.system}.aurora
      # self.packages.${pkgs.stdenv.hostPlatform.system}.dsh
      pkgs.nix-output-monitor
    ];
  };
}
