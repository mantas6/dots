{
  self,
  inputs,
  ...
}: {
  # Dedicated unprivileged user for coding agents, with its own T3 Code server.
  # The home is managed by hjem instead of a dots checkout.
  flake.modules.nixos."agents-ai-user" = {
    lib,
    config,
    pkgs-unstable,
    ...
  }: let
    user = "ai";
    home = "/home/${user}";
    port = 3774;

    agents = builtins.readFile ../../../etc/AGENTS.md;

    shell = lib.getExe config.users.users.${user}.shell;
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
      # Run user timers (e.g. trash-empty) without a login session
      linger = true;
      group = user;
      inherit home;
      packages = with pkgs-unstable; [
        pkgs-unstable-unfree.claude-code
        codex
        t3code
        git
        git-lfs
        delta
        gh
        jq
        ripgrep
      ];
    };

    # Contents are read in, so only these files (not the whole repo) reach the store
    hjem.users.${user}.files = {
      ".claude/CLAUDE.md".text = agents;
      ".codex/AGENTS.md".text = agents;
      ".config/git/config".text = builtins.readFile ../../../home/.config/git/config;
      ".config/git/ignore".text = builtins.readFile ../../../home/.config/git/ignore;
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
        ExecStart = "${shell} -lc 'exec ${t3} serve --mode web --port ${toString port} --host 0.0.0.0 --no-browser'";
        WorkingDirectory = home;
        Restart = "always";
        RestartSec = 2;
        NoNewPrivileges = true;
      };
    };
  };
}
