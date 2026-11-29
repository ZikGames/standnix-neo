{ ... }:
let
  hardware =
    {
      config,
      lib,
      modulesPath,
      ...
    }:
    {
      imports = [
        (modulesPath + "/installer/scan/not-detected.nix")
      ];

      boot.initrd.availableKernelModules = [
        "ahci"
        "ohci_pci"
        "ehci_pci"
        "pata_atiixp"
        "usbhid"
        "usb_storage"
        "sd_mod"
      ];
      boot.initrd.kernelModules = [ ];
      boot.kernelModules = [ "kvm-amd" ];
      boot.extraModulePackages = [ ];
      fileSystems."/" = {
        device = "/dev/disk/by-uuid/c3206eda-bbdf-4914-8c6f-b99c8f8be9fc";
        fsType = "ext4";
      };

      fileSystems."/boot" = {
        device = "/dev/disk/by-uuid/FD29-37FC";
        fsType = "vfat";
        options = [
          "fmask=0022"
          "dmask=0022"
        ];
      };

      fileSystems."/home" = {
        device = "/dev/disk/by-uuid/26540ed8-5b3b-473e-8aae-e0291908fc80";
        fsType = "btrfs";
      };

      fileSystems."/win" = {
        device = "/dev/disk/by-uuid/A44E2EB74E2E81E2";
        fsType = "ntfs";
        # Windows leaves the volume flagged dirty (fast startup, hibernation),
        # so ntfsck refuses and the mount fails. Keep the whole thing out of the
        # boot transaction: nothing references /win, mount it by hand when needed.
        options = [
          "nofail"
          "noauto"
        ];
        noCheck = true;
      };

      swapDevices = [
        { device = "/dev/disk/by-uuid/4b129734-69cc-4ca0-afe2-4d814ce5cbfb"; }
      ];

      networking.useDHCP = lib.mkDefault true;

      nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
      hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
    };
in
{
  flake.nixosModules.zik-pc-hardware = hardware;
  den.aspects.zik-pc.nixos.imports = [ hardware ];
}
