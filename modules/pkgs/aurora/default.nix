{
  perSystem =
    { pkgs, ... }:
    {
      packages.aurora = pkgs.callPackage ./_package.nix { };
    };
}
