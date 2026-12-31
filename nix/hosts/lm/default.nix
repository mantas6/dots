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
        containers-chatterbox-rocm
        jobs-os-upgrade-desktop
        services-ollama-rocm
        services-tailscale
        services-voicedm
      ])
      ++ [./_hardware.nix];

    disko.devices.disk.main-disk.device = "/dev/nvme0n1";

    features.wakeOnLanAdapterMAC = "10:ff:e0:6d:48:60";

    networking.hostName = "lm";

    # The local Ollama first, then the ones on `au`, `ox` and `w` (a Mac that is
    # not always on); the model picker offers all of them and marks those that
    # are down
    services.voicedm.ollamaUrls = [
      "http://localhost:11434"
      "http://au:11434"
      "http://ox:11434"
      "http://w:11434"
    ];

    # The local Chatterbox first, then the one on `au`; each session picks its
    # voice server in Settings, and one that is down is named when a call needs it
    services.voicedm.chatterboxUrls = [
      "http://localhost:8004"
      "http://au:8004"
    ];

    system.stateVersion = "26.05";
  };
}
