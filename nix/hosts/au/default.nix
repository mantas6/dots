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
        containers-chatterbox-cpu
        jobs-os-upgrade-desktop
        services-ollama-cpu
        integrations-beamng-agent-client
        agents-t3code-v2
      ])
      ++ [./_hardware.nix];

    disko.devices.disk.main-disk.device = "/dev/nvme0n1";

    users.users.mantas.hashedPassword = "$y$j9T$fIcGehDu1/rM/e8hG4g.X1$MMT3ELrTZhFXM0C9l2Yh231iJ6szLbVpJDrRV1Dlea.";

    features.wakeOnLanAdapterMAC = "84:47:09:97:3d:b3";

    networking.hostName = "au";

    system.stateVersion = "26.05";
  };
}
