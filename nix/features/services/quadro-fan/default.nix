{...}: {
  flake.modules.nixos."services-quadro-fan" = {pkgs, ...}: let
    # Which of the QUADRO's own sensors drives the fans.
    sensor = "Sensor 4";
    # "<°C>:<duty %>" points, interpolated in between.
    curve = "35:45 40:70 45:90 47:100";
    # Speed the fans are left at when the service stops.
    exitDuty = 70;

    quadroFan = pkgs.writeShellApplication {
      name = "quadro-fan";
      runtimeInputs = with pkgs; [liquidctl jq coreutils];
      text = builtins.readFile ./quadro-fan.bash;
    };
  in {
    environment.systemPackages = [pkgs.liquidctl];

    # Runs as root to open the QUADRO's hidraw device.
    systemd.services.quadro-fan = {
      description = "Set Aquacomputer QUADRO fan speeds from its temperature sensor";
      wantedBy = ["multi-user.target"];

      environment = {
        SENSOR = sensor;
        CURVE = curve;
        EXIT_DUTY = toString exitDuty;
      };

      serviceConfig = {
        ExecStart = "${quadroFan}/bin/quadro-fan";
        Restart = "always";
        RestartSec = 10;
      };
    };
  };
}
