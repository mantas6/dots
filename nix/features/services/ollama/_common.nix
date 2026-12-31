# Ollama served on the network. Shared by `services-ollama-cpu` and
# `services-ollama-rocm`, which pick the package
{...}: {
  services.ollama = {
    enable = true;
    host = "0.0.0.0";
    openFirewall = true;
    # Quantized KV cache needs flash attention; q8_0 cache roughly halves
    # KV cache memory use
    environmentVariables = {
      OLLAMA_FLASH_ATTENTION = "1";
      OLLAMA_KV_CACHE_TYPE = "q8_0";
    };
  };

  # Survive OOM kills (e.g. loading two models at once): keep the server
  # alive when only a runner is killed, and restart it if it dies itself
  systemd.services.ollama.serviceConfig = {
    OOMPolicy = "continue";
    Restart = "always";
    RestartSec = "5s";
  };
}
