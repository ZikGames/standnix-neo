{
  perSystem =
    { pkgs, ... }:
    {
      packages.dsh = pkgs.callPackage ./_package.nix { };
    };
}
