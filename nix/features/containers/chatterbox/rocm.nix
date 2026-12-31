# Chatterbox Turbo TTS on an AMD GPU through ROCm; the in-kernel amdgpu
# driver is enough
{...}: {
  flake.modules.nixos."containers-chatterbox-rocm" = {...}: {
    imports = [./_common.nix];

    virtualisation.oci-containers.containers.chatterbox = {
      # Pinned build of `main-rocm` (PyTorch 2.5.1 on ROCm 6.1, defaults to Turbo)
      image = "ghcr.io/devnen/chatterbox-tts-server:sha-f9fb21c-rocm";

      # ROCm compute (kfd) and render nodes; the container runs as root, so
      # host video/render group membership is not needed
      devices = ["/dev/kfd" "/dev/dri"];
      extraOptions = ["--security-opt=seccomp=unconfined"];

      # The RX 7600 (gfx1102) has no kernels in the ROCm build; run it as
      # gfx1100. Other cards may need another value, e.g. "10.3.0" for an
      # RX 6600/6700, or none at all
      environment.HSA_OVERRIDE_GFX_VERSION = "11.0.0";
    };
  };
}
