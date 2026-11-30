{
  den.aspects.opencode.homeManager =
    { pkgs, config, ... }:
    let
      horizonMcpWrapper = pkgs.writeShellScriptBin "horizon-mcp" ''
        CTL=$(ls -td "${config.home.homeDirectory}/.local/share/horizon-launcher/versions/"*/horizon-ctl 2>/dev/null | head -n1)
        if [ -z "$CTL" ]; then
          echo "horizon-ctl not found" >&2
          exit 1
        fi
        exec "$CTL" --socket "/run/user/$(id -u)/horizon-control.sock" mcp
      '';
    in
    {
      home.packages = [
        pkgs.opencode
        horizonMcpWrapper
      ];

      xdg.configFile."opencode/AGENTS.md".source = ./ai/AGENTS.md;

      # Skills are discovered under <config>/skills/<name>/SKILL.md.
      xdg.configFile."opencode/skills/home-sorting/SKILL.md".source = ./ai/skills/home-sorting/SKILL.md;
      xdg.configFile."opencode/skills/deai-code/SKILL.md".source = ./ai/skills/deai-code/SKILL.md;
      xdg.configFile."opencode/skills/decomment/SKILL.md".source = ./ai/skills/decomment/SKILL.md;

      xdg.configFile."opencode/opencode.json".text = builtins.toJSON {
        "$schema" = "https://opencode.ai/config.json";
        # Quota and token usage window: /quota, /quota_usage, /quota_status.
        plugins = [ "@slkiser/opencode-quota" ];
        model = "ollama/qwen2.5-coder:3b";
        compaction = {
          auto = false;
          keep = {
            tokens = 6000;
          };
        };
        mcp.servers.horizon-game = {
          type = "local";
          command = [ "${horizonMcpWrapper}/bin/horizon-mcp" ];
        };
        provider.ollama = {
          npm = "@ai-sdk/openai-compatible";
          name = "Ollama (local)";
          options.baseURL = "http://127.0.0.1:11434/v1";
          models."qwen2.5-coder:3b" = {
            name = "Qwen2.5 Coder 3B";
            limit = {
              context = 16384;
              output = 4096;
            };
          };
          models."qwen3:4b" = {
            name = "Qwen3 4B";
            limit = {
              context = 16384;
              output = 4096;
            };
          };
          models."qwen3:1.7b" = {
            name = "Qwen3 1.7B (thinking)";
            limit = {
              context = 16384;
              output = 4096;
            };
          };
          models."qwen3:0.6b" = {
            name = "Qwen3 0.6B (thinking)";
            limit = {
              context = 16384;
              output = 4096;
            };
          };
          models."qwen2.5-coder:7b" = {
            name = "Qwen2.5 Coder 7B";
            limit = {
              context = 16384;
              output = 4096;
            };
          };
        };
        provider.ollama-rpi5 = {
          npm = "@ai-sdk/openai-compatible";
          name = "Ollama (Pi 5)";
          options.baseURL = "http://192.168.1.1:11434/v1";
          models."gemma4:e2b-it-qat" = {
            name = "Gemma4 E2B (QAT, Pi 5)";
            limit = {
              context = 32768;
              input = 32768;
              output = 4096;
            };
          };
          models."gemma4:e4b" = {
            name = "Gemma4 4B (Pi 5)";
            limit = {
              context = 32768;
              input = 32768;
              output = 4096;
            };
          };
        };
      };
    };
}
