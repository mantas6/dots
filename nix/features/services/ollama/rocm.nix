# Ollama running models on an AMD GPU through ROCm. The in-kernel amdgpu
# driver is enough. nixpkgs builds ROCm kernels for most recent cards
# (RX 7600 included); others may need `services.ollama.rocmOverrideGfx`
{...}: {
  flake.modules.nixos."services-ollama-rocm" = {pkgs-unstable, ...}: {
    imports = [./_common.nix];

    services.ollama.package = pkgs-unstable.ollama-rocm;

    # Ollama looks for GPUs only once, when it starts, and stays on the CPU if
    # the driver is not loaded by then; load it before any service starts
    hardware.amdgpu.initrd.enable = true;
  };
}
