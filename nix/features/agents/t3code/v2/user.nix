# Dedicated unprivileged user for coding agents. Its home is managed by hjem
# instead of a dots checkout.
{...}: {
  flake.modules.nixos."agents-t3code-v2" = {...}: let
    inherit (import ./_vars.nix) user;

    agents = builtins.readFile ../../../../../etc/AGENTS.md;
  in {
    users.groups.${user} = {};
    users.users.${user} = {
      isNormalUser = true;
      # Run user timers (e.g. trash-empty) without a login session
      linger = true;
      group = user;
      home = "/home/${user}";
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
