{...}: {
  flake.modules.nixos."collections-desktop" = {
    self,
    pkgs,
    ...
  }: let
    serviceName = "pass-pull";
  in {
    programs.gnupg = {
      agent = {
        enable = true;
        pinentryPackage = pkgs.pinentry-qt;
        # Hide pinentry's "Save in password manager" checkbox (gnome-keyring)
        settings.no-allow-external-cache = "";
      };
    };

    environment.systemPackages = with pkgs; [
      pass
      self.packages.${pkgs.stdenv.hostPlatform.system}.rofi-pass
      pwgen
    ];

    systemd.user.services.${serviceName} = {
      script = "${pkgs.pass}/bin/pass git pull";

      path = with pkgs; [
        pass
        gitMinimal
      ];

      environment = {
        PASSWORD_STORE_DIR = "%h/.local/share/password-store";
      };

      restartIfChanged = false;
      unitConfig.X-StopOnRemoval = false;

      after = ["network-online.target"];
      wants = ["network-online.target"];

      serviceConfig = {
        Type = "oneshot";
      };

      startAt = "daily";
    };

    systemd.user.timers.${serviceName} = {
      timerConfig = {
        Persistent = true;
        RandomizedDelaySec = "5m";
      };
    };
  };
}
