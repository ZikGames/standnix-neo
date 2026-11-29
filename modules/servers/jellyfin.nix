{
  den.aspects.jellyfin.nixos = {
    services.jellyfin = {
      enable = true;
      openFirewall = true;
    };
  };
}
