# Caddy on the gaming host: BeamNG MCP at /, game files at /files/,
# writable unpacked mods at /mods/
{...}: {
  flake.modules.nixos."integrations-beamng-server" = {
    lib,
    pkgs,
    config,
    ...
  }: let
    inherit (import ./_vars.nix) port;
    home = config.users.users.mantas.home;
    # BeamNG's built-in MCP server only listens on 127.0.0.1:29292
    mcp = "127.0.0.1:29292";
    modsPort = 29294;
    gameDir = "${home}/.local/share/Steam/steamapps/common/BeamNG.drive";
    # Only unpacked mods, so installed repo mods and zips stay untouched
    modsDir = "${home}/.local/share/BeamNG/BeamNG.drive/current/mods/unpacked";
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
          redir /mods /mods/
          # Agents may delete their own mods, never the whole folder
          @modsRootDelete {
            method DELETE
            path /mods/
          }
          handle @modsRootDelete {
            respond "Forbidden" 403
          }
          handle /mods/* {
            reverse_proxy 127.0.0.1:${toString modsPort}
          }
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

    # Starts once the game has created its mods folder, even after boot
    systemd.paths.beamng-mods = {
      wantedBy = ["multi-user.target"];
      pathConfig.PathExists = modsDir;
    };

    # Runs as mantas so created files belong to the game's user; reachable
    # only through Caddy, which checks the token
    systemd.services.beamng-mods = {
      description = "Writable BeamNG unpacked mods";
      unitConfig.ConditionPathIsDirectory = modsDir;
      serviceConfig = {
        User = "mantas";
        ExecStart = "${lib.getExe pkgs.dufs} --bind 127.0.0.1 --port ${toString modsPort} --path-prefix mods --allow-upload --allow-delete ${modsDir}";
        Restart = "on-failure";
        # Sees nothing of home but the mods dir
        ProtectSystem = "strict";
        ProtectHome = "tmpfs";
        BindPaths = [modsDir];
        PrivateTmp = true;
        NoNewPrivileges = true;
      };
    };

    networking.firewall.allowedTCPPorts = [port];
  };
}
