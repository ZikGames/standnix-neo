{
  ...
}:
{
  # `nh` cleans up old generations; the repository path comes from
  # standnix.flakeDir, so we don't keep /home/<user> in the shared module.
  den.aspects.nh.nixos =
    { config, ... }:
    {
      programs.nh = {
        enable = true;
        flake = config.standnix.flakeDir;
        clean = {
          enable = true;
          extraArgs = "--keep-since 4d --keep 3";
        };
      };
    };
}
