{
  perSystem = { pkgs, ... }: {

    packages.casual-pre-loader = pkgs.callPackage (
      {
        lib,
        stdenv,
        fetchFromGitHub,
        makeWrapper,
        python3,
        qt6,
        wine,
      }:
      let
        valve-parsers = python3.pkgs.buildPythonPackage rec {
          pname = "valve-parsers";
          version = "1.2.2";
          pyproject = true;
          src = python3.pkgs.fetchPypi {
            pname = "valve_parsers";
            inherit version;
            sha256 = "5ffdae1e7613023ceb4b61ec8f49c1f74d874403bc417b92d9279746a2f26e9c";
          };
          build-system = [ python3.pkgs.setuptools ];
        };

        type-lens = python3.pkgs.buildPythonPackage rec {
          pname = "type-lens";
          version = "0.2.6";
          pyproject = true;
          src = python3.pkgs.fetchPypi {
            pname = "type_lens";
            inherit version;
            sha256 = "5d46ab3bc2dfafc174cad702eccb4418c31e38e258e87945a19d86ebc204d08b";
          };
          build-system = [ python3.pkgs.hatchling ];
          dependencies = [ python3.pkgs.typing-extensions ];
        };

        cappa = python3.pkgs.buildPythonPackage rec {
          pname = "cappa";
          version = "0.33.0";
          pyproject = true;
          src = python3.pkgs.fetchPypi {
            inherit pname version;
            sha256 = "dc4f7bc69effa4ab90da4ddc40c2a43dbd9bd4e7fbb199767babfc6a3ca9492e";
          };
          build-system = [ python3.pkgs.hatchling ];
          dependencies = with python3.pkgs; [
            rich
            type-lens
            typing-extensions
          ];
        };

        pygithubFixed = python3.pkgs.pygithub.overrideAttrs (_old: rec {
          version = "2.10.0";
          src = python3.pkgs.fetchPypi {
            pname = "pygithub";
            inherit version;
            sha256 = "90ff24ef1cd1bd57124c2a3869cafee9d7b066909129ecdaba2c2d1903bc118d";
          };
        });

        pythonEnv = python3.withPackages (
          ps: with ps; [
            more-itertools
            packaging
            pillow
            platformdirs
            pyqt6
            rich
            valve-parsers
            cappa
            pygithubFixed
          ]
        );
      in
      stdenv.mkDerivation (finalAttrs: {
        pname = "casual-pre-loader";
        version = "2.3.1";

        src = fetchFromGitHub {
          owner = "cueki";
          repo = "casual-pre-loader";
          tag = "v${finalAttrs.version}";
          fetchSubmodules = true;
          hash = "sha256-2UdyTd0gVBwHtb6RRxQYacfSef/nGEYvrPGR2LU+YJs=";
        };

        nativeBuildInputs = [ makeWrapper ];
        dontBuild = true;
        dontConfigure = true;

        installPhase = ''
          runHook preInstall
          mkdir -p $out/share/casual-pre-loader
          cp -r . $out/share/casual-pre-loader/
          makeWrapper ${pythonEnv}/bin/python3 $out/bin/casual-pre-loader \
            --add-flags "$out/share/casual-pre-loader/main.py --no-portable" \
            --prefix PATH : "${lib.makeBinPath [ wine ]}" \
            --prefix QT_QPA_PLATFORM_PLUGIN_PATH : "${qt6.qtbase}/${qt6.qtbase.qtPluginPrefix}/platforms"
          runHook postInstall
        '';

        meta = {
          description = "TF2 particle modifications via some wizardry";
          homepage = "https://github.com/cueki/casual-pre-loader";
          license = lib.licenses.gpl3Only;
          mainProgram = "casual-pre-loader";
          platforms = lib.platforms.linux;
        };
      })
    ) { };
  };
}
