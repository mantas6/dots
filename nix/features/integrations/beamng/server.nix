# Caddy on the gaming host: BeamNG MCP at /, game files at /files/,
# writable BeamNG user folder at /user/, and the describe mod at /describe/
# without the token (plain-text "what is around the car" for voice assistants):
#
#   curl http://ix:29293/describe/look
{...}: {
  flake.modules.nixos."integrations-beamng-server" = {
    lib,
    pkgs,
    config,
    ...
  }: let
    inherit (import ./_vars.nix) port describePort;
    home = config.users.users.mantas.home;
    # BeamNG's built-in MCP server only listens on 127.0.0.1:29292
    mcp = "127.0.0.1:29292";
    # Unix sockets instead of a TCP port, so only Caddy can reach the
    # unauthenticated user folder server: dufs' own in a dir only mantas can
    # open, and a systemd-owned one, mantas:caddy 0660, that Caddy connects to
    dufsSocket = "/run/beamng-user/dufs.sock";
    userSocket = "/run/beamng-user.sock";
    gameDir = "${home}/.local/share/Steam/steamapps/common/BeamNG.drive";
    userDir = "${home}/.local/share/BeamNG/BeamNG.drive/current";
    # Settings, cloud saves and caches stay out of reach
    privatePaths = ["settings" "temp" "knownFiles.json"];
    # The describe mod, installed by integrations-beamng-mods; the game
    # binds its listeners to loopback whatever address it is given
    describe = "127.0.0.1:${toString describePort}";
  in {
    # KEY=value file holding BEAMNG_TOKEN, loaded as root
    age.secrets.beamng-env.file = ../../../_lib/secrets/beamng-env.age;

    services.caddy = {
      enable = true;
      environmentFile = config.age.secrets.beamng-env.path;
      # Private and loopback clients only (private_ranges: 10/8, 172.16/12,
      # 192.168/16, 127/8, fd00::/8, ::1): no fixed LAN subnet to keep in step,
      # and ix can call itself by name, which resolves to loopback
      virtualHosts."http://:${toString port}".extraConfig = ''
        @describe {
          remote_ip private_ranges
          path /describe /describe/*
        }

        handle @describe {
          reverse_proxy ${describe}
        }

        @authorized {
          remote_ip private_ranges
          header Authorization "Bearer {$BEAMNG_TOKEN}"
        }

        handle @authorized {
          redir /user /user/
          handle /user/* {
            reverse_proxy unix/${userSocket}
          }
          # Older alias for unpacked mods
          redir /mods /mods/
          handle_path /mods/* {
            rewrite * /user/mods/unpacked{path}
            reverse_proxy unix/${userSocket}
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

    # Starts once the game has created its user folder, even after boot
    systemd.paths.beamng-user = {
      wantedBy = ["multi-user.target"];
      pathConfig.PathExists = userDir;
    };

    # Runs as mantas so created files belong to the game's user; reachable
    # only through Caddy, which checks the token
    systemd.services.beamng-user = {
      description = "Writable BeamNG user folder";
      unitConfig.ConditionPathIsDirectory = userDir;
      serviceConfig = {
        User = "mantas";
        ExecStart = "${lib.getExe pkgs.dufs} --bind ${dufsSocket} --path-prefix user --allow-upload --allow-delete --hidden ${lib.concatStringsSep "," privatePaths} ${userDir}";
        RuntimeDirectory = "beamng-user";
        RuntimeDirectoryMode = "0700";
        Restart = "on-failure";
        # Sees nothing of home but the user folder, minus its private paths;
        # "-" skips paths the game hasn't created yet
        ProtectSystem = "strict";
        ProtectHome = "tmpfs";
        BindPaths = [userDir];
        InaccessiblePaths = map (p: "-${userDir}/${p}") privatePaths;
        PrivateTmp = true;
        NoNewPrivileges = true;
      };
    };

    # dufs can't set its socket's owner or mode, so systemd holds the one
    # Caddy uses and the first connection starts the proxy to dufs
    systemd.sockets.beamng-user-proxy = {
      wantedBy = ["sockets.target"];
      listenStreams = [userSocket];
      socketConfig = {
        SocketUser = "mantas";
        SocketGroup = config.services.caddy.group;
        SocketMode = "0660";
      };
    };

    systemd.services.beamng-user-proxy = {
      requires = ["beamng-user.service"];
      after = ["beamng-user.service"];
      serviceConfig = {
        # Only mantas can open dufs' socket dir
        User = "mantas";
        ExecStart = "${config.systemd.package}/lib/systemd/systemd-socket-proxyd ${dufsSocket}";
        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateNetwork = true;
        PrivateTmp = true;
        NoNewPrivileges = true;
      };
    };

    networking.firewall.allowedTCPPorts = [port];
  };
}
