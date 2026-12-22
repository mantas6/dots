{
  self,
  inputs,
  ...
}: {
  flake.nixosConfigurations.lm = inputs.nixpkgs.lib.nixosSystem {
    modules = [self.modules.nixos."host-lm"];
  };

  flake.modules.nixos."host-lm" = {...}: {
    imports =
      (with self.modules.nixos; [
        base
        base-home
        disks-normal
        containers-chatterbox
        jobs-os-upgrade-desktop
        services-ollama
        services-tailscale
        services-voicedm
      ])
      ++ [./_hardware.nix];

    disko.devices.disk.main-disk.device = "/dev/nvme0n1";

    features.wakeOnLanAdapterMAC = "10:ff:e0:6d:48:60";

    networking.hostName = "lm";

    # RX 7600 (gfx1102) has no kernels in the ROCm build; run it as gfx1100
    virtualisation.oci-containers.containers.chatterbox.environment.HSA_OVERRIDE_GFX_VERSION = "11.0.0";

    # The local Ollama first, then the ones on `au` and `w` (a Mac that is not
    # always on); the model picker offers all of them and marks those that are down
    services.voicedm.ollamaUrls = [
      "http://localhost:11434"
      "http://au:11434"
      "http://w:11434"
    ];

    system.stateVersion = "26.05";
  };
}
