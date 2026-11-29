{
  den.aspects.limo.nixos = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      (limo.override { withUnrar = true; })
    ];
  };
}
