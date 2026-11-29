{ lib, ... }:
{
  den.default.nixos.system.stateVersion = lib.mkDefault "24.05";
  den.default.homeManager.home.stateVersion = lib.mkDefault "24.11";

  den.schema.user.classes = lib.mkDefault [ "homeManager" ];
}
