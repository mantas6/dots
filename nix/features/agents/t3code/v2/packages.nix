# Packages available to the agents user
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

    pkgs-unstable-unfree = import inputs.nixpkgs-unstable {
      system = pkgs-unstable.stdenv.hostPlatform.system;
      config.allowUnfreePredicate = pkg:
        builtins.elem (lib.getName pkg) ["claude-code"];
    };
  in {
    users.users.${user}.packages = with pkgs-unstable; [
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
      php85
      php85.packages.composer
      sqlite
      shfmt
      shellcheck
      alejandra

      self.packages.${pkgs-unstable.stdenv.hostPlatform.system}.bh
    ];
  };
}
