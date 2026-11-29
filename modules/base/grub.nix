{ self, inputs, ... }:
{
  flake-file.inputs.minegrub-theme.url = "github:Lxtharia/minegrub-theme";

  flake.nixosModules.grub =
    {
      pkgs,
      ...
    }:
    {
      imports = [ inputs.minegrub-theme.nixosModules.default ];
      boot = {
        loader.grub = {
          device = "nodev";
          efiSupport = true;
          useOSProber = true;
          extraConfig = ''
            GRUB_DISABLE_OS_PROBER=false
          '';
          minegrub-theme = {
            enable = true;
            splash = "100% Flakes!";
            background = "background_options/1.8  - [Classic Minecraft].png";
            boot-options-count = 4;
          };
        };
        plymouth = {
          enable = true;
          theme = "connect";
          themePackages = with pkgs; [
            (adi1090x-plymouth-themes.override {
              selected_themes = [ "connect" ];
            })
          ];
        };

        consoleLogLevel = 3;
        kernelParams = [
          "quiet"
          "udev.log_level=3"
          "systemd.show_status=auto"
        ];
        loader.timeout = 5;
        supportedFilesystems = [
          "ntfs"
          "btrfs"
        ];
      };
    };

  den.aspects.grub.nixos.imports = [ self.nixosModules.grub ];
}
