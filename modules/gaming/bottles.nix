{
  den.aspects.bottles.nixos = { pkgs, ... }: {
    nixpkgs.overlays = [
      (_final: prev: {
        pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
          (_python-final: python-prev: {
            patool = python-prev.patool.overrideAttrs (_: {
              doCheck = false;
            });
          })
        ];
      })
    ];
    environment.systemPackages = with pkgs; [
      (bottles.override { removeWarningPopup = true; })
    ];
  };
}
