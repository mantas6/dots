{...}: {
  flake.modules.nixos."collections-desktop" = {
    pkgs,
    lib,
    config,
    ...
  }: {
    options = {
      features.chromiumArgs = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [];
        example = ["--render-node-override=/dev/dri/by-path/pci-0000:03:00.0-render"];
        description = "Extra command line arguments for every pkgs.chromium on the host";
      };
    };

    config = {
      # A page can crash the GPU process (failed dmabuf import on amdgpu); after
      # three crashes Chromium stays in software rendering until restarted.
      # Overlay so every pkgs.chromium on the host gets the flags.
      nixpkgs.overlays = [
        (_: prev: {
          chromium = prev.chromium.override {
            commandLineArgs = ["--disable-gpu-process-crash-limit"] ++ config.features.chromiumArgs;
          };
        })
      ];

      environment.systemPackages = with pkgs; [
        # (chromium.override {enableWideVine = true;})
        chromium
      ];

      # nixpkgs.config.allowUnfreePredicate = pkg:
      #   builtins.elem (lib.getName pkg) [
      #     "chromium"
      #     "chromium-unwrapped"
      #     "widevine-cdm"
      #   ];

      programs.chromium = {
        enable = true;

        extensions = [
          "eimadpbcbfnmbkopoojfekhnkhdbieeh" # Dark Reader
        ];

        extraOpts = {
          "BrowserSignin" = 0;
          "SyncDisabled" = true;
          "PasswordManagerEnabled" = false;
          # Treat plain-HTTP t3code on ag as a secure context so navigator.clipboard works
          "OverrideSecurityRestrictionsOnInsecureOrigin" = ["http://ag:3773"];
        };
      };

      programs.firefox = {
        enable = true;
        policies = {};
        preferences = {};
      };
    };
  };
}
