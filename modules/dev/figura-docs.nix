{
  den.aspects.figura-docs.homeManager =
    { config, pkgs, ... }:
    let
      rev = "34467e4d99d82a24864e58ca679e81f2e493deec";

      vsdocs = pkgs.stdenvNoCC.mkDerivation {
        pname = "figura-vsdocs";
        version = "0.1.4-v3";
        src = pkgs.fetchurl {
          url = "https://github.com/GrandpaScout/FiguraRewriteVSDocs/archive/${rev}.tar.gz";
          sha256 = "280aba835bda20f9b448124f1ab9719b211d62b24bc9114ee18cf3af059938ca";
        };
        dontConfigure = true;
        dontBuild = true;
        installPhase = ''
          mkdir -p $out
          cp -r src/.vscode/docs $out/docs
          cp src/.vscode/avatar.schema.json $out/avatar.schema.json
        '';
      };

      luarc = (pkgs.formats.json { }).generate "luarc.json" (
        let
          base = builtins.fromJSON (builtins.readFile ./figura/luarc.json);
        in
        base
        // {
          workspace = base.workspace // {
            library = [ "${config.xdg.dataHome}/figura-vsdocs/docs" ];
          };
        }
      );

      init = pkgs.writeShellApplication {
        name = "figura-docs-init";
        text = ''
          dir="''${1:-.}"
          install -Dm644 ${luarc} "$dir/.luarc.json"
          echo "Done: $dir/.luarc.json (documentation is taken from ~/.local/share/figura-vsdocs/docs)"
        '';
      };
    in
    {
      xdg.dataFile."figura-vsdocs".source = vsdocs;
      home.packages = [ init ];

      programs.zed-editor.userSettings.lsp.json-language-server.settings.json.schemas = [
        {
          fileMatch = [ "**/avatar.json" ];
          url = "file://${config.home.homeDirectory}/.local/share/figura-vsdocs/avatar.schema.json";
        }
      ];
    };
}
