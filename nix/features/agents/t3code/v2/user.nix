# Dedicated unprivileged user for coding agents. Its home is managed by hjem
# instead of a dots checkout.
{
  self,
  inputs,
  ...
}: {
  flake.modules.nixos."agents-t3code-v2" = {
    lib,
    pkgs-unstable,
    ...
  }: let
    inherit (import ./_vars.nix) user;

    agents = builtins.readFile ../../../../../etc/AGENTS.md;

    pkgs-unstable-unfree = import inputs.nixpkgs-unstable {
      system = pkgs-unstable.stdenv.hostPlatform.system;
      config.allowUnfreePredicate = pkg:
        builtins.elem (lib.getName pkg) ["claude-code"];
    };
  in {
    imports = [inputs.hjem.nixosModules.default];

    users.groups.${user} = {};
    users.users.${user} = {
      isNormalUser = true;
      # Run user timers (e.g. trash-empty) without a login session
      linger = true;
      group = user;
      home = "/home/${user}";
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
        fd

        # Toolchains and linters agents expect; project specifics belong in devShells
        python3
        uv
        nodejs_24
        go
        gcc
        gnumake
        shfmt
        shellcheck
        alejandra

        self.packages.${pkgs-unstable.stdenv.hostPlatform.system}.bh
      ];
    };

    # Contents are read in, so only these files (not the whole repo) reach the store
    hjem.users.${user}.files = {
      ".claude/CLAUDE.md".text = agents;
      ".codex/AGENTS.md".text = agents;
      ".config/git/config".text = builtins.readFile ../../../../../home/.config/git/config;
      ".config/git/ignore".text = builtins.readFile ../../../../../home/.config/git/ignore;
    };
  };
}
