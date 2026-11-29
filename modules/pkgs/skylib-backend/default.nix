{
  perSystem =
    { pkgs, ... }:
    {
      packages.skylib-backend = pkgs.callPackage ./_package.nix { };
    };
}
