{
  self,
  inputs,
  ...
}: {
  # Dedicated unprivileged user for coding agents, with its own T3 Code server.
  # The home is managed by hjem instead of a dots checkout.
  flake.modules.nixos."agents-ai-user" = {
    lib,
    pkgs,
    pkgs-unstable,
    ...
  }: let
    user = "ai";
    home = "/home/${user}";
    port = 3774;

    agents = builtins.readFile ../../../etc/AGENTS.md;

    bash = lib.getExe pkgs.bashInteractive;
    t3 = "${pkgs-unstable.t3code}/bin/t3";

    pkgs-unstable-unfree = import inputs.nixpkgs-unstable {
      system = pkgs-unstable.stdenv.hostPlatform.system;
      config.allowUnfreePredicate = pkg:
        builtins.elem (lib.getName pkg) ["claude-code"];
    };
  in {
    imports = [
      inputs.hjem.nixosModules.default
      self.modules.nixos."agents-t3code-browser"
    ];

    users.groups.${user} = {};
    users.users.${user} = {
      isNormalUser = true;
      group = user;
      inherit home;
      packages = with pkgs-unstable; [
        pkgs-unstable-unfree.claude-code
        codex
        t3code
        git
        gh
        jq
        ripgrep
      ];
    };

    # Contents are read in, so only these files (not the whole repo) reach the store
    hjem.users.${user}.files = {
      ".claude/CLAUDE.md".text = agents;
      # Copied, not linked, as Claude writes to it; reset on each activation
      ".claude/settings.json" = {
        text = builtins.readFile ../../../home/.claude/settings.json;
        type = "copy";
      };
      ".codex/AGENTS.md".text = agents;
      ".config/git/config".text = ''
        [user]
        	email = 6524518+mantas6@users.noreply.github.com
        	name = Mantas

        [init]
        	defaultBranch = main

        [push]
        	autoSetupRemote = true

        [fetch]
        	prune = true

        [credential "https://github.com"]
        	helper =
        	helper = !/usr/bin/env gh auth git-credential
      '';
    };

    systemd.services.t3code-ai = {
      description = "T3 Code server (${user})";
      wantedBy = ["multi-user.target"];
      after = ["network-online.target"];
      wants = ["network-online.target"];
      environment.T3CODE_HOME = "${home}/.local/share/t3";
      serviceConfig = {
        User = user;
        Group = user;
        # Login shell picks up the per-user package profile on PATH
        ExecStart = "${bash} -lc 'exec ${t3} serve --mode web --port ${toString port} --host 0.0.0.0 --no-browser'";
        WorkingDirectory = home;
        Restart = "always";
        RestartSec = 2;
        NoNewPrivileges = true;
      };
    };
  };
}
