{ inputs, ... }:
{
  flake-file.inputs.git-hooks-nix.url = "github:cachix/git-hooks.nix";
  imports = [ inputs.git-hooks-nix.flakeModule ];

  perSystem = {
    pre-commit = {
      settings = {
        excludes = [
          "template.nix"
          "figura"
        ];
        hooks = {
          nixfmt.enable = true;
          deadnix.enable = true;
          statix.enable = false;
          end-of-file-fixer = {
            enable = true;
            excludes = [
              "^README\.md$"
              # sops files are rewritten only by sops; a whitespace fix there
              # is not worth touching ciphertext.
              "^secrets/"
            ];
          };
          trim-trailing-whitespace.enable = true;
          # Both hooks shell out to `nix run`, and the flake check runs them in
          # a sandbox without a nix binary. Keep them available by hand:
          # `nix run .#write-files`, `nix run .#render-workflows`.
          write-files = {
            enable = true;
            entry = "nix run .#write-files";
            pass_filenames = false;
            stages = [ "manual" ];
          };
          render-workflows = {
            enable = true;
            entry = "nix run .#render-workflows";
            pass_filenames = false;
            stages = [ "manual" ];
          };
        };
      };
    };
  };
}
