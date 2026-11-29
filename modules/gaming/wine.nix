{
  den.aspects.wine.nixos = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      wineWow64Packages.waylandFull
      wine
    ];

  };
}
