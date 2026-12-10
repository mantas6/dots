{
  self,
  inputs,
  ...
}: {
  flake.nixosConfigurations.ag = inputs.nixpkgs.lib.nixosSystem {
    modules = [self.modules.nixos."host-ag"];
  };

  flake.modules.nixos."host-ag" = {...}: {
    imports =
      (with self.modules.nixos; [
        base
        base-home
        disks-normal

        jobs-os-upgrade
        jobs-dots-sync

        # purposes-app-server

        collections-develop
        progs-shell
        services-docker
        integrations-beamng-client
        agents-claude-timer
        agents-codex-timer
        agents-t3code
        agents-cli-proxy-api
      ])
      ++ [./_hardware.nix];

    disko.devices.disk.main-disk.device = "/dev/nvme0n1";

    users.users.mantas.hashedPassword = "$y$j9T$Is9kgYLgnNB0KU58g9Xnb.$FavpbfQrGhGZEpKpEBqC0OTaL9DzEzJfoBaoF9a9Fx3";

    features.wakeOnLanAdapterMAC = "a8:2b:dd:4e:10:2e";

    networking.hostName = "ag";

    system.stateVersion = "26.05";
  };
}
