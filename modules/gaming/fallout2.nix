{
  den.aspects.fallout2.nixos = { pkgs, ... }: {
    environment.systemPackages = [
      pkgs.fallout2-ce
    ];
  };
}
