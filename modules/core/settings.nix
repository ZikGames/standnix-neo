{
  ...
}:
{
  # Settings that can't be derived from the system but are used in shared
  # aspects. Everything personal to the owner is defined here once,
  # other modules take their values from here.
  den.aspects.settings.nixos =
    { config, lib, ... }:
    {
      options.standnix = {
        username = lib.mkOption {
          type = lib.types.str;
          default = "zik";
          description = "Main user of the system.";
        };

        homeDir = lib.mkOption {
          type = lib.types.str;
          default = "/home/${config.standnix.username}";
          description = "Home directory of the main user.";
        };

        flakeDir = lib.mkOption {
          type = lib.types.str;
          default = "${config.standnix.homeDir}/standnix";
          description = "Copy of this repository on the machine (needed by the `nh` command).";
        };
      };
    };
}
