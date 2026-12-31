{
  self,
  inputs,
  ...
}: {
  flake.nixosConfigurations.ox = inputs.nixpkgs.lib.nixosSystem {
    modules = [self.modules.nixos."host-ox"];
  };

  flake.modules.nixos."host-ox" = {...}: {
    imports =
      (with self.modules.nixos; [
        base
        base-home
        disks-efi
        jobs-os-upgrade-desktop
        services-ollama-rocm
      ])
      ++ [./_hardware.nix];

    disko.devices.disk.main-disk.device = "/dev/nvme0n1";

    features.wakeOnLanAdapterMAC = "84:47:09:aa:8e:ca";

    networking.hostName = "ox";

    system.stateVersion = "26.11";
  };
}
