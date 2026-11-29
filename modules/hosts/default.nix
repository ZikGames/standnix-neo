{ inputs, den, ... }:
let
  pi =
    builder: args:
    builder (
      args
      // {
        specialArgs = (args.specialArgs or { }) // {
          inherit inputs;
          nixos-raspberrypi = inputs.nixos-raspberrypi;
        };
      }
    );
in
{
  flake-file.inputs.nixos-raspberrypi.url = "github:nvmd/nixos-raspberrypi/main";

  # Each host explicitly accepts the nixos content of its users
  # (accounts, groups). After 2027-01-01 this will become the mandatory
  # behavior of den (#694); for now, it's a way to enable it without warnings.
  den.schema.host.includes = [ den.batteries.user-aspects ];

  den.hosts.x86_64-linux.zik-pc = {
    # flag for the user-zik aspect: autologin and desktop groups
    desktop = true;
    # zik's password is taken from sops only on this host
    passwordSecret = ../../secrets/zik-pc.yaml;
    users.zik = { };
  };

  den.hosts.aarch64-linux.zik-rpi5-sd = {
    hostName = "zik-rpi5";
    instantiate = pi inputs.nixos-raspberrypi.lib.nixosInstaller;
    # the gateway needs only the account, without home-manager and desktop
    users.zik.classes = [ "user" ];
  };

}
