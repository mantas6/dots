# Ollama running models on the CPU
{...}: {
  flake.modules.nixos."services-ollama-cpu" = {pkgs-unstable, ...}: {
    imports = [./_common.nix];

    services.ollama.package = pkgs-unstable.ollama-cpu;
  };
}
