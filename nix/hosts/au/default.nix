{
  self,
  inputs,
  ...
}: {
  flake.nixosConfigurations.au = inputs.nixpkgs.lib.nixosSystem {
    modules = [self.modules.nixos."host-au"];
  };

  flake.modules.nixos."host-au" = {...}: {
    imports =
      (with self.modules.nixos; [
        base
        base-home
        disks-efi
        jobs-os-upgrade-desktop
        services-ollama
        agents-t3code-v2
      ])
      ++ [./_hardware.nix];

    disko.devices.disk.main-disk.device = "/dev/nvme0n1";

    features.wakeOnLanAdapterMAC = "84:47:09:97:3d:b3";

    networking.hostName = "au";

    system.stateVersion = "26.05";
  };
}
