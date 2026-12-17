{...}: {
  flake.modules.nixos."services-ollama" = {pkgs-unstable, ...}: {
    services.ollama = {
      enable = true;
      host = "0.0.0.0";
      openFirewall = true;
      package = pkgs-unstable.ollama-cpu;
      # Quantized KV cache needs flash attention; a smaller context and q8_0
      # cache keep memory use low
      environmentVariables = {
        OLLAMA_FLASH_ATTENTION = "1";
        OLLAMA_KV_CACHE_TYPE = "q8_0";
        OLLAMA_CONTEXT_LENGTH = "8192";
      };
    };

    # Survive OOM kills (e.g. loading two models at once): keep the server
    # alive when only a runner is killed, and restart it if it dies itself
    systemd.services.ollama.serviceConfig = {
      OOMPolicy = "continue";
      Restart = "always";
      RestartSec = "5s";
    };
  };
}
