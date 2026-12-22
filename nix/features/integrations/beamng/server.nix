# Caddy on the gaming host: BeamNG MCP at /, game files at /files/,
# BeamNG user folder at /user/ (writable unpacked mods and vehicle configs)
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
    # Unix sockets instead of a TCP port, so only Caddy can reach the
    # unauthenticated user folder server: dufs' own in a dir only mantas can
    # open, and a systemd-owned one, mantas:caddy 0660, that Caddy connects to
    dufsSocket = "/run/beamng-user/dufs.sock";
    userSocket = "/run/beamng-user.sock";
    gameDir = "${home}/.local/share/Steam/steamapps/common/BeamNG.drive";
    userDir = "${home}/.local/share/BeamNG/BeamNG.drive/current";
    # Writable inside the otherwise read-only user folder; installed repo
    # mods and zips stay untouched
    writableDirs = ["mods/unpacked" "vehicles"];
    # Settings, cloud saves and caches stay out of reach
    privatePaths = ["settings" "temp" "knownFiles.json"];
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

        # Only unpacked mods may be deleted or moved away
        @protected {
          method DELETE MOVE
          not path /user/mods/unpacked/* /mods/*
        }

        handle @authorized {
          # route keeps the order below, so the 403 check runs first
          route {
            respond @protected "Forbidden" 403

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
      description = "BeamNG user folder, writable mods and vehicle configs";
      unitConfig.ConditionPathIsDirectory = userDir;
      serviceConfig = {
        User = "mantas";
        ExecStart = "${lib.getExe pkgs.dufs} --bind ${dufsSocket} --path-prefix user --allow-upload --allow-delete --hidden ${lib.concatStringsSep "," privatePaths} ${userDir}";
        RuntimeDirectory = "beamng-user";
        RuntimeDirectoryMode = "0700";
        Restart = "on-failure";
        # Sees nothing of home but the user folder, read-only apart from
        # the writable dirs; "-" skips paths the game hasn't created yet
        ProtectSystem = "strict";
        ProtectHome = "tmpfs";
        BindReadOnlyPaths = [userDir];
        BindPaths = map (d: "-${userDir}/${d}") writableDirs;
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
