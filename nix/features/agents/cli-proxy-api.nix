# CLIProxyAPI, an OpenAI/Gemini/Claude compatible API backed by the accounts
# logged into it (see README). Clients are not authenticated, so it only
# listens on localhost
{self, ...}: {
  flake.modules.nixos."agents-cli-proxy-api" = {
    lib,
    pkgs,
    ...
  }: let
    name = "cli-proxy-api";
    stateDir = "/var/lib/${name}";
    package = self.packages.${pkgs.stdenv.hostPlatform.system}.cli-proxy-api;
  in {
    # For the one-time provider logins
    environment.systemPackages = [package];

    # Holds no secrets: accounts are stored in the auth directory
    environment.etc."${name}/config.yaml".source = (pkgs.formats.yaml {}).generate "${name}-config.yaml" {
      config-version = 8;
      server = {
        host = "127.0.0.1";
        port = 8317;
      };
      # An empty key turns the management API off
      management = {
        secret-key = "";
        disable-control-panel = true;
      };
      access.api-keys = [];
      oauth.auth-dir = stateDir;
    };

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
        ExecStart = "${lib.getExe package} --config /etc/${name}/config.yaml";
        StateDirectory = name;
        StateDirectoryMode = "0700";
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
