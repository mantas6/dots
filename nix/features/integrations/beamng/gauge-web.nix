# gauge-web instrument cluster on the gaming host: dashboard for the LAN on
# http://<host>:8500, its BeamNG mod copied into mods/unpacked of the native
# build's user folder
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

    # The mod as scripts/install-mod.sh lays it out, with the port filled in
    protocol = pkgs.runCommand "gaugeweb.lua" {} ''
      sed 's/^local TARGET_PORT = .*/local TARGET_PORT = ${toString modPort}/' \
        ${src}/mod/lua/vehicle/protocols/gaugeweb.lua >$out
      grep -qx 'local TARGET_PORT = ${toString modPort}' $out
    '';
    modFiles = {
      "lua/vehicle/protocols/gaugeweb.lua" = protocol;
      "scripts/gaugeweb/modScript.lua" = "${src}/mod/scripts/gaugeweb/modScript.lua";
    };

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

    # Copies, not store symlinks, so the game reads them like any other mod
    hjem.users.mantas = {
      enable = true;
      xdg.data.files =
        lib.mapAttrs' (rel: source: {
          name = "BeamNG/BeamNG.drive/current/mods/unpacked/gaugeweb/${rel}";
          value = {
            type = "copy";
            inherit source;
          };
        })
        modFiles;
    };
  };
}
