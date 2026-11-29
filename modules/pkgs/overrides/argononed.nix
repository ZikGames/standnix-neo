{ ... }:
{
  den.aspects.argononed-fix = {
    nixos = { ... }: {
      nixpkgs.overlays = [
        (final: prev: {
          argononed = prev.argononed.overrideAttrs (old: {
            nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [
              final.buildPackages.dtc
            ];
            preConfigure = (old.preConfigure or "") + ''
              mkdir -p "$TMPDIR/fakebin"
              ln -s "$(command -v $CC)" "$TMPDIR/fakebin/gcc"
              export PATH="$TMPDIR/fakebin:$PATH"
            '';
          });
        })
      ];
    };
  };
}
