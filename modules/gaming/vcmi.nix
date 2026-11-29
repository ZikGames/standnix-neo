{
  den.aspects.vcmi.nixos = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      vcmi
    ];
  };
}
