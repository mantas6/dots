{...}: {
  perSystem = {pkgs, ...}: let
    # Upstream's prebuilt release, patched to run on NixOS. nixpkgs builds from
    # source and lags weeks behind; the t3code-update workflow bumps the JSON.
    release = builtins.fromJSON (builtins.readFile ./t3code-bin.json);
    inherit (release) version;
    base = "https://github.com/pingdotgg/t3code/releases/download/v${version}";
  in {
    # CLI and web server (`t3 serve`)
    packages.t3code-bin = pkgs.stdenv.mkDerivation {
      pname = "t3code-bin";
      inherit version;

      src = pkgs.fetchurl {
        url = "${base}/t3-${version}-linux-x64.tar.gz";
        hash = release.cli;
      };

      nativeBuildInputs = [pkgs.autoPatchelfHook];
      buildInputs = [pkgs.stdenv.cc.cc.lib pkgs.vulkan-loader];
      # Bundled musl prebuilds sit beside the glibc ones and are never loaded
      autoPatchelfIgnoreMissingDeps = ["libc.musl-x86_64.so.1"];
      dontStrip = true;

      installPhase = ''
        runHook preInstall
        mkdir -p $out/libexec $out/bin
        cp -r . $out/libexec/t3
        ln -s $out/libexec/t3/t3 $out/bin/t3
        runHook postInstall
      '';

      meta.mainProgram = "t3";
    };

    # Electron desktop app
    packages.t3code-desktop-bin = let
      pname = "t3code-desktop";
      src = pkgs.fetchurl {
        url = "${base}/T3-Code-x86_64.AppImage";
        hash = release.desktop;
      };
      extracted = pkgs.appimageTools.extractType2 {inherit pname version src;};
    in
      pkgs.appimageTools.wrapType2 {
        inherit pname version src;

        extraInstallCommands = ''
          install -Dm444 ${extracted}/t3code.desktop $out/share/applications/t3code.desktop
          substituteInPlace $out/share/applications/t3code.desktop \
            --replace-fail 'Exec=AppRun' 'Exec=${pname}'
          cp -r ${extracted}/usr/share/icons $out/share/icons
        '';

        meta.mainProgram = pname;
      };
  };
}
