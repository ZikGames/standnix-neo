{
  inputs,
  ...
}:
{
  flake-file.inputs.wrapper-modules.url = "github:BirdeeHub/nix-wrapper-modules";
  perSystem =
    { pkgs, ... }:
    let
      # In noctalia.json, @wallpapers@ is used instead of the home directory:
      # wallpapers come from the repository, so the path is in the store, not /home/<user>.
      settingsFile = pkgs.replaceVars ./noctalia.json {
        wallpapers = toString ../../../config/wallpapers;
      };
    in
    {
      packages.noctalia-cwrapped = inputs.wrapper-modules.wrappers.noctalia-shell.wrap {
        inherit pkgs;
        package = pkgs.noctalia;
        settings = (builtins.fromJSON (builtins.readFile settingsFile)).settings;
      };
    };
}
