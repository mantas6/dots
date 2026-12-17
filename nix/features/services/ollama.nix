{...}: {
  flake.modules.nixos."services-ollama" = {pkgs-unstable, ...}: {
    services.ollama = {
      enable = true;
      host = "0.0.0.0";
      openFirewall = true;
      package = pkgs-unstable.ollama-cpu;
      # Quantized KV cache needs flash attention; q8_0 cache keeps memory use
      # low with a large context
      environmentVariables = {
        OLLAMA_FLASH_ATTENTION = "1";
        OLLAMA_KV_CACHE_TYPE = "q8_0";
        OLLAMA_CONTEXT_LENGTH = "65536";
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
