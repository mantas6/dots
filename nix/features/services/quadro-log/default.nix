{...}: {
  flake.modules.nixos."services-quadro-log" = {pkgs, ...}: let
    stateDir = "quadro-log";

    quadroLog =
      pkgs.writers.writePython3Bin "quadro-log" {
        libraries = [pkgs.python3Packages.liquidctl];
      }
      (builtins.readFile ./quadro-log.py);
  in {
    environment.systemPackages = [pkgs.liquidctl];

    # Runs as root to open the QUADRO's hidraw device and read CPU power.
    systemd.services.quadro-log = {
      description = "Log Aquacomputer QUADRO and system temperatures";
      wantedBy = ["multi-user.target"];

      serviceConfig = {
        ExecStart = "${quadroLog}/bin/quadro-log /var/lib/${stateDir}/log.csv";
        StateDirectory = stateDir;
        Restart = "always";
        RestartSec = 10;
      };
    };
  };
}
