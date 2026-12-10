# gauge-web instrument cluster on the gaming host: dashboard for the LAN on
# http://<host>:8500, its BeamNG mod copied into the native build's user folder
{inputs, ...}: {
  flake.modules.nixos."integrations-beamng-gauge-web" = {
    lib,
    pkgs,
    ...
  }: let
    src = inputs.gauge-web;
    port = 8500;
    # UDP port the mod sends to, baked into the mod and forced in the settings
    modPort = 4445;
    dataDir = "/var/lib/gauge-web";

    # What scripts/install-mod.sh does, as a zip the game loads from mods/
    mod = pkgs.runCommand "gaugeweb.zip" {nativeBuildInputs = [pkgs.zip];} ''
      cp -r ${src}/mod mod
      chmod -R u+w mod
      cd mod
      protocol=lua/vehicle/protocols/gaugeweb.lua
      sed -i 's/^local TARGET_PORT = .*/local TARGET_PORT = ${toString modPort}/' $protocol
      grep -qx 'local TARGET_PORT = ${toString modPort}' $protocol
      # Fixed times and order keep the zip reproducible
      find . -exec touch -t 198001010000 {} +
      find . -type f | sort | zip -qX $out -@
    '';

    # Merged over the UI-edited settings on every start
    settings = pkgs.writeText "gauge-web-settings.json" (builtins.toJSON {
      mod = {
        enabled = true;
        port = modPort;
      };
    });
  in {
    imports = [inputs.hjem.nixosModules.default];

    systemd.services.gauge-web = {
      description = "gauge-web BeamNG instrument cluster";
      wantedBy = ["multi-user.target"];
      after = ["network.target"];
      path = [pkgs.jq];
      environment.GAUGE_WEB_DATA_DIR = dataDir;
      preStart = ''
        f=${dataDir}/settings.json
        [[ -f $f ]] || echo '{}' >$f
        jq -s '.[0] * .[1]' $f ${settings} >$f.tmp
        mv $f.tmp $f
      '';
      serviceConfig = {
        ExecStart = "${lib.getExe pkgs.nodejs} ${src}/server/index.js --port ${toString port}";
        DynamicUser = true;
        StateDirectory = "gauge-web";
        Restart = "on-failure";
      };
    };

    networking.firewall.allowedTCPPorts = [port];

    # A copy, not a store symlink, so the game reads it like any other mod
    hjem.users.mantas = {
      enable = true;
      xdg.data.files."BeamNG/BeamNG.drive/current/mods/gaugeweb.zip" = {
        type = "copy";
        source = mod;
      };
    };
  };
}
