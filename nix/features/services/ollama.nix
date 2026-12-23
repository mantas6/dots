{...}: {
  flake.modules.nixos."services-ollama" = {
    pkgs-unstable,
    lib,
    ...
  }: {
    services.ollama = {
      enable = true;
      host = "0.0.0.0";
      openFirewall = true;
      package = lib.mkDefault pkgs-unstable.ollama-cpu;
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

  # Runs models on an AMD GPU through ROCm; use together with `services-ollama`.
  # The in-kernel amdgpu driver is enough. nixpkgs builds ROCm kernels for
  # most recent cards (RX 7600 included); others may need
  # `services.ollama.rocmOverrideGfx`
  flake.modules.nixos."services-ollama-rocm" = {pkgs-unstable, ...}: {
    services.ollama.package = pkgs-unstable.ollama-rocm;
  };
}
