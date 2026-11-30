{
  # CPU-only ollama on the gateway, reachable from the LAN for opencode on zik-pc.
  # eth0 is a trusted interface, so no firewall opening is needed.
  den.aspects.ollama-rpi5.nixos =
    { pkgs, ... }:
    {
      services.ollama = {
        enable = true;
        package = pkgs.ollama;
        host = "192.168.1.1";
        port = 11434;
        loadModels = [
          "gemma4:e2b-it-qat"
          "gemma4:e4b"
        ];

        environmentVariables = {
          OLLAMA_CONTEXT_LENGTH = "32768";
          OLLAMA_FLASH_ATTENTION = "1";
          OLLAMA_KV_CACHE_TYPE = "q8_0";
          OLLAMA_NUM_PARALLEL = "1";
          OLLAMA_MAX_LOADED_MODELS = "1";
          OLLAMA_KEEP_ALIVE = "30m";
        };
      };

      # Inference must never starve DNS, DHCP or the proxy: the model takes
      # every core it can get, but loses every scheduling contest to them.
      systemd.services.ollama.serviceConfig.CPUWeight = 50;
    };
}
