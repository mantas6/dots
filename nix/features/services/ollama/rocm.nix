# Ollama running models on an AMD GPU through ROCm. The in-kernel amdgpu
# driver is enough. nixpkgs builds ROCm kernels for most recent cards
# (RX 7600 included); others may need `services.ollama.rocmOverrideGfx`
{...}: {
  flake.modules.nixos."services-ollama-rocm" = {pkgs-unstable, ...}: {
    imports = [./_common.nix];

    services.ollama.package = pkgs-unstable.ollama-rocm;
  };
}
