{...}: {
  # T3's browser downloads a generic chrome-headless-shell binary, run it via nix-ld
  flake.modules.nixos."agents-t3code-browser" = {pkgs, ...}: {
    programs.nix-ld = {
      enable = true;
      libraries = with pkgs; [
        glib
        nspr
        nss
        at-spi2-core
        dbus
        libx11
        libxcomposite
        libxdamage
        libxext
        libxfixes
        libxrandr
        libxcb
        libgbm
        expat
        libxkbcommon
        systemdLibs
        alsa-lib
      ];
    };
  };
}
