{
  den.aspects.nix-settings.nixos =
    { lib, ... }:
    {
      nix.settings = {
        auto-optimise-store = true;

        connect-timeout = 5;
        stalled-download-timeout = 30;
        download-attempts = 3;
        substituters = lib.mkBefore [
          "https://mirror.yandex.ru/nixos/"
        ];

        experimental-features = [
          "nix-command"
          "flakes"
          "pipe-operators"
        ];
        trusted-users = [
          "root"
          "@wheel"
        ];
        # The nixos-raspberrypi cache answers 404 for most paths, and this nix
        # (2.34.9) turns that into a failed daemon request — every unrelated
        # build on zik-pc died in it. It lives on the gateway and in the
        # deployment script now, where aarch64 paths are actually wanted.
      };
      nixpkgs.config.allowUnfree = true;
    };
}
