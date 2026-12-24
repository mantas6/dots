# T3 Code server run as the dedicated agents user (see user.nix)
{...}: {
  flake.modules.nixos."agents-t3code-v2" = {
    lib,
    config,
    pkgs-unstable,
    ...
  }: let
    inherit (import ./_vars.nix) user port;
    inherit (config.users.users.${user}) home;

    shell = lib.getExe config.users.users.${user}.shell;
    t3 = "${pkgs-unstable.t3code}/bin/t3";
  in {
    imports = [../_browser.nix];

    systemd.services.t3code = {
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
