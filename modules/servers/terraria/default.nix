{
  ...
}:
{
  den.aspects.terraria.nixos =
    { config, ... }:
    {
      users.users.${config.standnix.username}.extraGroups = [
        "docker"
        "terraria"
      ];
    };
}
