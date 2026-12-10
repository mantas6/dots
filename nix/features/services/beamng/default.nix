# BeamNG MCP and game files, shared over the LAN behind one bearer token.
#
#   services-beamng         token for scripting (BEAMNG_TOKEN, BEAMNG_URL in shells)
#   services-beamng-server  caddy proxy on the gaming host
#   services-beamng-hermes  MCP server entry for Hermes
#
#   curl -H "Authorization: Bearer $BEAMNG_TOKEN" "$BEAMNG_URL/files/"
{...}: let
  host = "ix";
  port = 29293;
  url = "http://${host}:${toString port}";

  # Shared by every module below; the key makes it import once per host
  common = {config, ...}: let
    env = config.age.secrets.beamng-env.path;
  in {
    key = "services-beamng-common";

    # KEY=value file holding BEAMNG_TOKEN
    age.secrets.beamng-env = {
      file = ../../../_lib/secrets/beamng-env.age;
      owner = "mantas";
    };

    environment.variables.BEAMNG_URL = url;
    environment.extraInit = ''
      if [ -r ${env} ]; then set -a; . ${env}; set +a; fi
    '';
  };
in {
  flake.modules.nixos."services-beamng" = {
    imports = [common];
  };

  flake.modules.nixos."services-beamng-server" = {
    lib,
    config,
    ...
  }: let
    # BeamNG's built-in MCP server only listens on 127.0.0.1:29292
    mcp = "127.0.0.1:29292";
    gameDir = "${config.users.users.mantas.home}/.local/share/Steam/steamapps/common/BeamNG.drive";
  in {
    imports = [common];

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

  flake.modules.nixos."services-beamng-hermes" = {config, ...}: {
    imports = [common];

    services.hermes-agent = {
      environmentFiles = [config.age.secrets.beamng-env.path];
      environment.BEAMNG_URL = url;

      # Hermes expands ${VAR} from its env file, keeping the token out of the store
      mcpServers.beamng = {
        # Path is BeamNG's, the proxy passes it through unchanged
        url = "${url}/mcp";
        headers.Authorization = "Bearer \${BEAMNG_TOKEN}";
      };

      # Let terminal and code execution reach the API and game files
      settings.terminal.env_passthrough = ["BEAMNG_TOKEN" "BEAMNG_URL"];
    };
  };
}
