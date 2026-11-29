{
  inputs,
  ...
}:
{
  flake-file.inputs.files.url = "github:mightyiam/files";
  flake-file.inputs.files.flake = false;
  imports = [ "${inputs.files}/flake-module.nix" ];

  perSystem = {
    files.writer.app = true;
    files.file = {
      # README.md is written by hand: the detailed text doesn't fit into the generator,
      # and `nix run .#write-files` would overwrite it with a stub.
      ".gitignore".text = builtins.readFile ./gitignore;
    };
  };

}
