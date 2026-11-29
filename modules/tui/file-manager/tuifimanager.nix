{
  den.aspects.tuifimanager.nixos = { pkgs, ... }: {
    environment.systemPackages = [
      pkgs.tuifimanager
    ];
  };
  perSystem = {
  };
}
