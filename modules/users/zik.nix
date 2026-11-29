{ den, ... }:
{
  # User zik: account and personal settings shared across all hosts.
  # Desktop apps live in the `zik@zik-pc` aspect.
  den.aspects.zik = {
    includes = [ den.aspects.sops ];

    nixos =
      {
        config,
        host,
        lib,
        pkgs,
        ...
      }:
      let
        passwordSecret = host.passwordSecret or null;
        hasPassword = passwordSecret != null;
      in
      {
        sops.secrets.zik-password = lib.mkIf hasPassword {
          sopsFile = passwordSecret;
          neededForUsers = true;
        };

        users.mutableUsers = lib.mkIf hasPassword false;

        users.users.zik = {
          isNormalUser = true;
          description = "zik";
          shell = pkgs.zsh;
          ignoreShellProgramCheck = true;
          extraGroups = [
            "wheel"
          ]
          ++ lib.optionals (host.desktop or false) [
            "networkmanager"
            "pipewire"
            "video"
            "audio"
          ];
          # The real password is the sops hash above. This placeholder only
          # applies on a host without a password secret and is to be changed
          # on first login.
          initialPassword = lib.mkIf (!hasPassword) "changeme";
          hashedPasswordFile = lib.mkIf (
            hasPassword && config.sops.secrets ? zik-password
          ) config.sops.secrets.zik-password.path;
          openssh.authorizedKeys.keys = [
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHFk7Q0GeJunEDWZTJIQV93YrIFtnNCkcnx7wnzkderc zik@zik-pc"
          ];
        };

        # autologin only on desktop
        services.getty.autologinUser = lib.mkIf (host.desktop or false) "zik";

        virtualisation.vmVariant = {
          users.mutableUsers = lib.mkForce true;
          users.users.zik.hashedPasswordFile = lib.mkForce null;
          users.users.zik.initialPassword = lib.mkForce "changeme";
        };
      };
  };
}
