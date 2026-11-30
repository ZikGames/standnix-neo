{ self, inputs, ... }:
{
  flake-file.inputs.nixpkgs-2511.url = "github:NixOS/nixpkgs/nixos-25.11";

  flake.nixosModules.ollama =
    { lib, pkgs, ... }:
    let
      cudaPkgs = import inputs.nixpkgs-2511 {
        inherit (pkgs.stdenv.hostPlatform) system;
        config = {
          allowUnfree = true;
          cudaSupport = true;
          cudaCapabilities = [ "6.1" ];
          cudaForwardCompat = false;
        };
      };
      ollamaCuda = cudaPkgs.ollama-cuda;
    in
    {
      services.ollama = {
        enable = true;
        package = ollamaCuda;
        host = "127.0.0.1";
        port = 11434;
        loadModels = [
          "qwen2.5-coder:3b"
          "qwen3:4b"
          "qwen3:1.7b"
          "qwen3:0.6b"
        ];

        environmentVariables = {
          OLLAMA_CONTEXT_LENGTH = "4096";
          OLLAMA_FLASH_ATTENTION = "1";
          OLLAMA_KV_CACHE_TYPE = "q8_0";
          OLLAMA_NUM_PARALLEL = "1";
          OLLAMA_MAX_LOADED_MODELS = "1";
          OLLAMA_KEEP_ALIVE = "30m";
          OLLAMA_GPU_OVERHEAD = "268435456";
        };
      };

      systemd.services.ollama.serviceConfig.PrivateDevices = lib.mkForce false;
    };

  den.aspects.ollama.nixos.imports = [ self.nixosModules.ollama ];
}
