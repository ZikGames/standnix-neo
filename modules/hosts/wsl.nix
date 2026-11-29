{ den, ... }:
{
  flake-file.inputs.nixos-wsl = {
    url = "github:nix-community/NixOS-WSL/main";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.hosts.x86_64-linux.zik-wsl = {
    wsl.enable = true;
    users.zik.classes = [ "user" ];
  };

  den.aspects.zik-wsl = {
    includes = [ den.aspects.base ];
  };
}
