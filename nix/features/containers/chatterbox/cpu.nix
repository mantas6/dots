# Chatterbox Turbo TTS on the CPU
{...}: {
  flake.modules.nixos."containers-chatterbox-cpu" = {...}: {
    imports = [./_common.nix];

    # Pinned build of `main-cpu` (defaults to Turbo)
    virtualisation.oci-containers.containers.chatterbox.image = "ghcr.io/devnen/chatterbox-tts-server:sha-f9fb21c-cpu";
  };
}
