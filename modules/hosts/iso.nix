{ den, ... }:
{
  den.hosts.x86_64-linux.iso = { };

  den.aspects.iso = {
    includes = with den.aspects; [
      nix-settings
      locale-ru
      x11
    ];

    nixos =
      {
        config,
        lib,
        pkgs,
        modulesPath,
        ...
      }:
      {
        imports = [ "${modulesPath}/installer/cd-dvd/installation-cd-minimal.nix" ];

        nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
        system.stateVersion = "26.05";

        boot = {
          initrd.availableKernelModules = [
            "ahci"
            "ohci_pci"
            "ehci_pci"
            "pata_atiixp"
            "usbhid"
            "sd_mod"
          ];
          kernelModules = [ "kvm-amd" ];
          supportedFilesystems = [
            "ntfs"
            "btrfs"
          ];
          zfs.forceImportRoot = false;
        };

        networking.useDHCP = lib.mkDefault true;
        hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

        security.rtkit.enable = true;
        services.pipewire = {
          enable = true;
          alsa.enable = true;
          alsa.support32Bit = true;
          pulse.enable = true;
        };

        programs.zsh = {
          enable = true;
          enableCompletion = true;
          autosuggestions.enable = true;
          ohMyZsh = {
            enable = true;
            plugins = [
              "git"
              "vi-mode"
            ];
            theme = "gallifrey";
          };
        };
        programs.nix-ld.enable = true;

        users.users.zik = {
          isNormalUser = true;
          description = "zik";
          extraGroups = [
            "networkmanager"
            "pipewire"
            "wheel"
            "video"
            "audio"
          ];
          shell = pkgs.zsh;
        };
        services.getty.autologinUser = lib.mkForce "zik";
        security.sudo.wheelNeedsPassword = false;

        environment.systemPackages = with pkgs; [
          ranger
          gparted
          htop-vim
          neovim
        ];

        console.colors = [
          "1e1e2e"
          "181825"
          "313244"
          "45475a"
          "585b70"
          "cdd6f4"
          "f5e0dc"
          "b4befe"
          "f38ba8"
          "fab387"
          "f9e2af"
          "a6e3a1"
          "94e2d5"
          "89b4fa"
          "cba6f7"
          "f2cdcd"
        ];
      };
  };
}
