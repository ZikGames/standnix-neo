{
  stdenvNoCC,
  fetchurl,
  writeShellApplication,
  writeText,
}:
let
  version = "0.2.0-rc.2";

  node = stdenvNoCC.mkDerivation {
    pname = "nodejs-official";
    version = "22.19.0";
    src = fetchurl {
      url = "https://nodejs.org/dist/v22.19.0/node-v22.19.0-linux-x64.tar.xz";
      sha256 = "c0649af18e6a24f6fe5535a3e86b341dd49a8e71117c8b68bde973ef834f16f2";
    };
    dontConfigure = true;
    dontBuild = true;
    dontFixup = true;
    installPhase = ''
      mkdir -p $out
      cp -r . $out
    '';
  };

  settings = writeText "dsh-settings.yaml" ''
    llm-pi-ai:
      providers:
        ollama:
          displayName: Ollama
          apiKeyEnv: OLLAMA_API_KEY
          api: openai-completions
          baseURL: http://127.0.0.1:11434/v1
          compat:
            supportsDeveloperRole: false
            maxTokensField: max_tokens
          models:
            - id: qwen2.5-coder:3b
              name: Qwen2.5 Coder 3B
              contextWindow: 16384
              maxTokens: 4096
    agent-default-model:
      provider: ollama
      model: qwen2.5-coder:3b
  '';
in
(writeShellApplication {
  name = "dsh";
  text = ''
    export PATH=${node}/bin:$PATH
    prefix="''${XDG_DATA_HOME:-$HOME/.local/share}/dsh"
    export npm_config_cache="$prefix/npm-cache"
    export DSH_HOME="''${DSH_HOME:-$HOME/.dsh}"
    # API key for the ollama route: the server doesn't check it, but dsh requires a non-empty value
    export OLLAMA_API_KEY="''${OLLAMA_API_KEY:-ollama}"

    if [ ! -x "$prefix/bin/dsh" ]; then
      npm install --global --prefix "$prefix" "@deepseek-ai/dsh@${version}"
    fi
    exec "$prefix/bin/dsh" "$@"
  '';
}).overrideAttrs
  (old: {
    passthru = (old.passthru or { }) // {
      inherit node settings version;
    };
  })
