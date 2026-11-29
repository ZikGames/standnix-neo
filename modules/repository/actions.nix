{ inputs, ... }:
{
  flake-file.inputs.actions-nix = {
    url = "github:nialov/actions.nix";
    inputs.flake-parts.follows = "flake-parts";
    inputs.git-hooks.follows = "git-hooks-nix";
  };
  imports = [ inputs.actions-nix.flakeModules.default ];

  flake.actions-nix.workflows.".github/workflows/test.yml" = {
    on = {
      pull_request = { };
      push = { };
    };

    concurrency = {
      group = "\${{ github.workflow }}-\${{ github.ref }}";
      cancel-in-progress = true;
    };

    jobs.flake-check = {
      name = "Nix flake check \${{ matrix.os }}";
      runs-on = "\${{ matrix.os }}";
      strategy.matrix.os = [
        "ubuntu-latest"
        "macos-latest"
      ];
      steps = [
        {
          uses = "wimpysworld/nothing-but-nix@main";
          "if" = "matrix.os == 'ubuntu-latest'";
        }
        { uses = "DeterminateSystems/nix-installer-action@main"; }
        { uses = "DeterminateSystems/magic-nix-cache-action@main"; }
        { uses = "actions/checkout@v5"; }
        { run = "nix flake metadata"; }
        {
          run = ''
            cat <<-EOF > modules/ci-runtime.nix
            {
              _module.args.CI = true;
            }
            EOF
          '';
        }
        { run = "nix flake check"; }
      ];
    };
  };
}
