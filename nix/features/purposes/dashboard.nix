{...}: {
  flake.modules.nixos."purposes-dashboard" = {
    self,
    config,
    pkgs,
    ...
  }: {
    services.getty.autologinUser = "mantas";

    age.secrets = {
      sat-base-url.owner = "mantas";
      dashboard-token = {
        file = ./../../_lib/secrets/dashboard-token.age;
        owner = "mantas";
      };
    };

    console.font = "ter-732n";

    fonts.packages = [pkgs.nerd-fonts.anonymice];

    # kmscon's hwaccel no longer enables this implicitly
    hardware.graphics.enable = true;

    services.kmscon = {
      enable = true;
      config = {
        drm = true;
        hwaccel = true;
        font-name = "AnonymicePro Nerd Font Mono";
        font-engine = "pango";
        font-size = 30;
        dpms-timeout = 0;
      };
    };

    boot.blacklistedKernelModules = ["psmouse"];

    environment.loginShellInit = ''
      if [ -z "$DISPLAY" ] && [ "$XDG_VTNR" = "1" ]; then
        SAT_URL_PATH=${config.age.secrets.sat-base-url.path} \
        SAT_TOKEN_PATH=${config.age.secrets.dashboard-token.path} \
          exec ${self.packages.${pkgs.stdenv.hostPlatform.system}.sat}/bin/sat dashboard --follow
      fi
    '';
  };
}
