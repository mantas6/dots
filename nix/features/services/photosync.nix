{...}: {
  flake.modules.nixos."services-photosync" = {
    self,
    config,
    pkgs,
    ...
  }: let
    HOME = "/home/mantas";
    PHOTOSYNC_CACHE = "${HOME}/.local/state/photosync";
    PHOTOSYNC_LEGACY_CACHE = "${HOME}/.dots/srv/photosync/cache";
    PHOTOSYNC_ORIGINALS = "${HOME}/Pictures/Gallery/Originals";
    PHOTOSYNC_SITE = "${HOME}/Pictures/Gallery/Site";

    photosyncPkg = self.packages.${pkgs.stdenv.hostPlatform.system}.photosync;
  in {
    age.secrets = {
      sat-base-url.owner = "mantas";
      notifications-token = {
        file = ./../../_lib/secrets/notifications-token.age;
        owner = "mantas";
      };
    };

    systemd.services.photosync = {
      description = "Photosync — auto-import photos from external devices";
      wantedBy = ["multi-user.target"];
      after = ["network.target"];

      environment = {
        inherit PHOTOSYNC_CACHE PHOTOSYNC_ORIGINALS PHOTOSYNC_SITE;

        # photosync-notify shells out to the `sat` CLI, which reads the base
        # URL and auth token from these files.
        SAT_URL_PATH = config.age.secrets.sat-base-url.path;
        SAT_TOKEN_PATH = config.age.secrets.notifications-token.path;
      };

      preStart = ''
        mkdir -p ${PHOTOSYNC_CACHE} ${PHOTOSYNC_ORIGINALS} ${PHOTOSYNC_SITE}

        # One-time move of per-device cache lists from the pre-nix layout, so
        # already imported photos are not re-imported and re-listed.
        legacy=${PHOTOSYNC_LEGACY_CACHE}
        if [ -d "$legacy" ]; then
          find "$legacy" -maxdepth 1 -name '*.list' -exec mv -n -t ${PHOTOSYNC_CACHE} {} +
          rm -f "$legacy/.gitignore"
          rmdir --ignore-fail-on-non-empty "$legacy"
        fi
      '';

      serviceConfig = {
        ExecStart = "${photosyncPkg}/bin/photosync-watch";
        User = "mantas";
        Restart = "always";
        RestartSec = "10s";
        Type = "simple";
        SupplementaryGroups = ["docker"];
      };
    };

    services.udisks2.enable = true;

    security.polkit.extraConfig = ''
      polkit.addRule(function(action, subject) {
        if (subject.user == "mantas" &&
            action.id.indexOf("org.freedesktop.udisks2.") == 0) {
          return polkit.Result.YES;
        }
      });
    '';

    services.caddy = {
      enable = true;
      user = "mantas";

      globalConfig = ''
        auto_https off
      '';

      virtualHosts = {
        "http://:8079" = {
          extraConfig = ''
            root * ${PHOTOSYNC_SITE}
            file_server
          '';
        };

        "http://:8080" = {
          extraConfig = ''
            root * ${PHOTOSYNC_ORIGINALS}
            file_server
          '';
        };

        "http://gal" = {
          extraConfig = ''
            reverse_proxy http://localhost:8079
          '';
        };
      };
    };

    environment.systemPackages = [photosyncPkg pkgs.exiftool];
  };

  perSystem = {
    config,
    pkgs,
    ...
  }: {
    packages.photosync = pkgs.stdenv.mkDerivation {
      pname = "photosync";
      version = "0.1.0";
      src = ../../../opt/photosync/.;

      nativeBuildInputs = [pkgs.makeWrapper];

      installPhase = ''
        runHook preInstall

        mkdir -p "$out/bin"
        install -Dm755 bin/* "$out/bin/"

        for prog in "$out"/bin/*; do
          wrapProgram "$prog" --prefix PATH : ${
          pkgs.lib.makeBinPath [
            config.packages.sat
            pkgs.udev
            pkgs.udisks2
            pkgs.util-linux
            pkgs.exiftool
            pkgs.coreutils
            pkgs.diffutils
            pkgs.findutils
            pkgs.gawk
            pkgs.gnused
            pkgs.gnugrep
            pkgs.docker
            pkgs.bash
          ]
        }:"$out/bin"
        done

        runHook postInstall
      '';
    };
  };
}
