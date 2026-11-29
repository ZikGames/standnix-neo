{
  den.aspects.steam-tui.nixos = { pkgs, ... }: {
    environment.systemPackages = [
      pkgs.steam-tui
      pkgs.steam-cmd
    ];
  };
}
