{ self, ... }:
{
  den.aspects.server-mode.nixos =
    { pkgs, ... }:
    {
      specialisation.server = {
        inheritParentConfig = false;
        configuration =
          { lib, ... }:
          {
            imports = [
              self.nixosModules.grub
              self.nixosModules.zik-pc-hardware
              self.nixosModules.nvidia
              self.nixosModules.ollama
            ];
            system.stateVersion = "24.05";
            nixpkgs.config.allowUnfree = true;
            networking.hostName = "zik-pc-server";
            nix.settings.experimental-features = [
              "nix-command"
              "flakes"
            ];

            fileSystems."/" = lib.mkForce {
              device = "/dev/disk/by-uuid/26540ed8-5b3b-473e-8aae-e0291908fc80";
              fsType = "btrfs";
              options = [ "subvol=.server-root" ];
            };

            fileSystems."/host-root" = {
              device = "/dev/disk/by-uuid/c3206eda-bbdf-4914-8c6f-b99c8f8be9fc";
              fsType = "ext4";
              options = [
                "ro"
                "noatime"
              ];
              neededForBoot = true;
            };
            fileSystems."/nix/store" = {
              device = "/host-root/nix/store";
              fsType = "none";
              options = [
                "bind"
                "ro"
              ];
              neededForBoot = true;
              depends = [ "/host-root" ];
            };

            services.openssh = {
              enable = true;
              settings = {
                PasswordAuthentication = false;
                PermitRootLogin = "no";
              };
            };

            environment.systemPackages = with pkgs; [
              jdk25_headless
            ];

            programs.zsh.enable = true;

            users.users.zik = {
              isNormalUser = true;
              description = "zik";
              # Console-only rescue account: change this placeholder after the
              # first login.
              initialPassword = "changeme";
              extraGroups = [
                "networkmanager"
                "pipewire"
                "wheel"
                "video"
                "audio"
              ];
              shell = pkgs.zsh;
            };
          };
      };
    };
}
