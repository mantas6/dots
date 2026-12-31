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
        containers-chatterbox-cpu
        jobs-os-upgrade-desktop
        services-ollama-cpu
      ])
      ++ [./_hardware.nix];

    disko.devices.disk.main-disk.device = "/dev/nvme0n1";

    networking.hostName = "ox";

    system.stateVersion = "26.11";
  };
}
