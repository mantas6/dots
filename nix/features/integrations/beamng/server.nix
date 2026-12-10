# Caddy on the gaming host: BeamNG MCP at /, game files at /files/
{...}: {
  flake.modules.nixos."integrations-beamng-server" = {
    lib,
    config,
    ...
  }: let
    inherit (import ./_vars.nix) port;
    # BeamNG's built-in MCP server only listens on 127.0.0.1:29292
    mcp = "127.0.0.1:29292";
    gameDir = "${config.users.users.mantas.home}/.local/share/Steam/steamapps/common/BeamNG.drive";
  in {
    imports = [./_common.nix];

    services.caddy = {
      enable = true;
      environmentFile = config.age.secrets.beamng-env.path;
      virtualHosts."http://:${toString port}".extraConfig = ''
        @authorized {
          remote_ip 10.0.1.0/24
          header Authorization "Bearer {$BEAMNG_TOKEN}"
        }

        handle @authorized {
          handle_path /files/* {
            root * ${gameDir}
            file_server browse
          }
          handle {
            reverse_proxy ${mcp} {
              header_up Host {upstream_hostport}
              flush_interval -1
            }
          }
        }

        handle {
          respond "Unauthorized" 401
        }
      '';
    };

    # Expose only the game dir from home; "-" skips it while not installed
    systemd.services.caddy.serviceConfig = {
      ProtectHome = lib.mkForce "tmpfs";
      BindReadOnlyPaths = ["-${gameDir}"];
    };

    networking.firewall.allowedTCPPorts = [port];
  };
}
