{
  den.aspects.openmw.nixos = { pkgs, ... }: {
    environment.systemPackages = [
      pkgs.openmw
    ];
  };
}
