{
  den.aspects.openxray.nixos = { pkgs, ... }: {
    environment.systemPackages = [
      pkgs.openxray
    ];
  };
}
