{...}: {
  flake.modules.nixos."collections-desktop" = {pkgs, ...}: {
    # A page can crash the GPU process (failed dmabuf import on amdgpu); after
    # three crashes Chromium stays in software rendering until restarted.
    # Overlay so every pkgs.chromium on the host gets the flag.
    nixpkgs.overlays = [
      (_: prev: {
        chromium = prev.chromium.override {
          commandLineArgs = ["--disable-gpu-process-crash-limit"];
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
}
