{
  den.aspects.windowmaker.nixos = {
    services.xserver.windowManager.windowmaker.enable = true;
  };
  den.aspects.windowmaker.homeManager = { pkgs, ... }: {
    home.packages = with pkgs; [
      dockapps.wmsystemtray
    ];
  };
}
