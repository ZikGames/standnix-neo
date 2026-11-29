{
  den.aspects.hydralauncher.nixos = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [ hydralauncher ];
  };
}
