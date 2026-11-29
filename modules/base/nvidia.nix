{ self, ... }:
{
  flake.nixosModules.nvidia =
    { config, ... }:
    {
      services.xserver.videoDrivers = [ "nvidia" ];
      hardware = {
        nvidia = {
          package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
          modesetting.enable = true;
          powerManagement.enable = true;
          powerManagement.finegrained = false;
          open = false;
          nvidiaSettings = false;
        };
        graphics = {
          enable = true;
          enable32Bit = true;
        };
      };
    };

  den.aspects.nvidia.nixos.imports = [ self.nixosModules.nvidia ];
}
