{
  den.aspects.vscode.homeManager =
    {
      pkgs,
      ...
    }:
    {
      programs.vscode = {
        enable = true;
        package = pkgs.vscode-fhs;
        profiles.default = {
          extensions = with pkgs.vscode-extensions; [
            woberg.godot-dotnet-tools
            jnoortheen.nix-ide
          ];
          userSettings = {
          };
        };
      };
      home.packages = with pkgs; [
        blockbench
      ];
    };
}
