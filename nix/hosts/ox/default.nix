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
        containers-lemonade
        disks-efi
        jobs-os-upgrade-desktop
        services-ollama-rocm
      ])
      ++ [./_hardware.nix];

    disko.devices.disk.main-disk.device = "/dev/nvme0n1";

    features.wakeOnLanAdapterMAC = "84:47:09:aa:8e:ca";

    # Let the GPU use up to 112 GiB of system RAM (in 4 KiB pages; the default is
    # half of RAM). Expects the BIOS to reserve the minimum of GPU memory
    boot.kernelParams = ["ttm.pages_limit=29360128"];

    networking.hostName = "ox";

    system.stateVersion = "26.11";
  };
}
