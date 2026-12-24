# CLIProxyAPI, an OpenAI/Gemini/Claude compatible API backed by the accounts
# logged into it (see README). Served on the network, clients need the API key
# generated on the first start
{self, ...}: {
  flake.modules.nixos."agents-cli-proxy-api" = {
    lib,
    pkgs,
    ...
  }: let
    name = "cli-proxy-api";
    port = 8317;
    stateDir = "/var/lib/${name}";
    package = self.packages.${pkgs.stdenv.hostPlatform.system}.cli-proxy-api;

    configTemplate = (pkgs.formats.yaml {}).generate "${name}-config.yaml" {
      config-version = 8;
      server = {
        host = "0.0.0.0";
        inherit port;
      };
      # An empty key turns the management API off
      management = {
        secret-key = "";
        disable-control-panel = true;
      };
      access.api-keys = ["@API_KEY@"];
      oauth.auth-dir = stateDir;
    };

    # Keeps the API key out of the store
    renderConfig = pkgs.writeShellApplication {
      name = "${name}-render-config";
      runtimeInputs = [pkgs.openssl];
      text =
        /*
        bash
        */
        ''
          umask 077
          key_file="$STATE_DIRECTORY/api-key"
          [[ -s "$key_file" ]] || openssl rand -hex 32 >"$key_file"

          key=$(<"$key_file")
          config=$(<${configTemplate})
          printf '%s\n' "''${config/@API_KEY@/"$key"}" >"$RUNTIME_DIRECTORY/config.yaml"
        '';
    };
  in {
    # For the one-time provider logins
    environment.systemPackages = [package];

    networking.firewall.allowedTCPPorts = [port];

    users.groups.${name} = {};
    users.users.${name} = {
      isSystemUser = true;
      group = name;
      home = stateDir;
    };

    systemd.services.${name} = {
      description = "CLIProxyAPI";
      wantedBy = ["multi-user.target"];
      after = ["network-online.target"];
      wants = ["network-online.target"];
      serviceConfig = {
        User = name;
        Group = name;
        ExecStartPre = lib.getExe renderConfig;
        ExecStart = "${lib.getExe package} --config /run/${name}/config.yaml";
        StateDirectory = name;
        StateDirectoryMode = "0700";
        RuntimeDirectory = name;
        RuntimeDirectoryMode = "0700";
        WorkingDirectory = stateDir;
        Restart = "always";
        RestartSec = "5s";
        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectSystem = "strict";
        ProtectHome = true;
      };
    };
  };
}
