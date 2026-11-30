{
  den.aspects.rpi5.nixos =
    {
      lib,
      pkgs,
      inputs,
      ...
    }:
    {
      disabledModules = [
        "${inputs.nixos-raspberrypi}/modules/installer/raspberrypi-installer.nix"
      ];
      boot.swraid.enable = lib.mkForce false;
      environment.systemPackages = [ pkgs.raspberrypi-eeprom ];
      security.sudo.wheelNeedsPassword = false;

      system.stateVersion = "25.11";
      boot.zfs.forceImportRoot = false;

      # Main Nix settings come from the base aspect (nix-settings).
      # Only what is specific to the gateway is here.
      nix.settings.trusted-users = [ "zik" ];

      # aarch64 paths come from the nixos-raspberrypi cache. It is deliberately
      # not in the shared settings: it answers 404 for most paths and this nix
      # (2.34.9) fails the whole request on that, which broke every build on
      # zik-pc.
      nix.settings.extra-substituters = [
        "https://nixos-raspberrypi.cachix.org"
      ];
      nix.settings.extra-trusted-public-keys = [
        "nixos-raspberrypi.cachix.org-1:4iMO9LXa8BqhU+Rpg6LQKiGa2lsNh/j2oiYLNOQ5sPI="
      ];

      # markdown-it-py's checks pull pytest-regressions -> matplotlib -> the rpi
      # ffmpeg -> wayland -> mdbook -> rustc, none cached for aarch64: hours of
      # source builds on the Pi. The gateway does not run python package tests.
      nixpkgs.overlays = [
        (final: prev: {
          python313 = prev.python313.override {
            packageOverrides = pyfinal: pyprev: {
              markdown-it-py = pyprev.markdown-it-py.overridePythonAttrs { doCheck = false; };

              # pihole-ftl -> mbedtls 4 -> jsonschema -> rpds-py (Rust extension).
              # cache.nixos.org has no aarch64 build for this revision, so the
              # whole maturin -> cargo -> rustc chain would be compiled from
              # source. The upstream manylinux aarch64 wheel is the same version.
              "rpds-py" = pyfinal.buildPythonPackage {
                pname = "rpds-py";
                version = "0.30.0";
                format = "wheel";
                src = final.fetchurl {
                  url = "https://files.pythonhosted.org/packages/58/70/faed8186300e3b9bdd138d0273109784eea2396c68458ed580f885dfe7ad/rpds_py-0.30.0-cp313-cp313-manylinux_2_17_aarch64.manylinux2014_aarch64.whl";
                  hash = "sha256-J3HGwVlzNH9Q/s5B/ER8BUt6wq4FAjiM47ZzjNNm49Q=";
                };
                nativeBuildInputs = [ final.autoPatchelfHook ];
                buildInputs = [
                  final.stdenv.cc.cc.lib
                  final.zlib
                ];
                doCheck = false;
              };
            };
          };
          # mbedtls checks alone also pull jsonschema; keep its checks off.
          mbedtls = prev.mbedtls.overrideAttrs { doCheck = false; };

          # security.acme calls ${pkgs.flock}/bin/flock. That package is
          # discoteq/flock, and its man page is built with ronn -> ruby ->
          # nokogiri -> cargo -> rustc, none of it cached for aarch64. util-linux
          # already ships a compatible flock (-n, fd and command forms).
          flock = final.runCommandLocal "flock-util-linux" { } ''
            mkdir -p $out/bin
            ln -s ${final.util-linux}/bin/flock $out/bin/flock
          '';
        })
      ];

      services.openssh = {
        enable = true;
        ports = [ 2222 ];
        openFirewall = true;
        settings = {
          PasswordAuthentication = false;
          UseDns = false;
          PermitRootLogin = "prohibit-password";
        };
      };

      time.timeZone = "Europe/Moscow";

      zramSwap.enable = false;
      services.journald.extraConfig = ''
        SystemMaxUse=100M
        RuntimeMaxUse=50M
      '';
      fileSystems."/".options = [ "noatime" ];
      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 14d";
      };

      networking = {
        interfaces.eth0 = {
          useDHCP = false;
          ipv4.addresses = [
            {
              address = "192.168.1.1";
              prefixLength = 24;
            }
          ];
        };
        defaultGateway = {
          address = "192.168.0.1";
          interface = "wld0";
          metric = 100;
        };
        hostName = lib.mkDefault "zik-rpi5";
      };
      # No RTC battery: rpi5-clock restores a saved time at boot, timesyncd then
      # corrects the drift once wld0 is up.
      services.timesyncd.enable = true;
      nixpkgs.hostPlatform = "aarch64-linux";

      users.users.root.openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHFk7Q0GeJunEDWZTJIQV93YrIFtnNCkcnx7wnzkderc zik@zik-pc"
      ];
      # the zik account comes from the user-zik aspect
    };
}
