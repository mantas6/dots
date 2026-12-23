{...}: {
  perSystem = {pkgs, ...}: {
    # Upstream's prebuilt FrankenPHP release (embedded ZTS PHP, glibc build),
    # patched to run on NixOS. Hydra only caches nixpkgs' frankenphp against
    # php84, so this is the cheap way to run it on PHP 8.6. Callers add their
    # PHP ini via `.override {phpExtraConfig = "...";}`.
    packages.frankenphp-bin = pkgs.callPackage ({
      lib,
      stdenv,
      fetchurl,
      autoPatchelfHook,
      makeWrapper,
      cacert,
      writeTextDir,
      phpExtraConfig ? "",
    }: let
      caBundle = "${cacert}/etc/ssl/certs/ca-bundle.crt";

      # The embedded OpenSSL looks for /etc/ssl/cert.pem, which NixOS lacks.
      iniDir = writeTextDir "frankenphp.ini" ''
        openssl.cafile = ${caBundle}
        curl.cainfo = ${caBundle}

        ${phpExtraConfig}
      '';
    in
      stdenv.mkDerivation (finalAttrs: {
        pname = "frankenphp-bin";
        # Upstream rebuilds and re-uploads (--clobber) the *latest* release's
        # binaries nightly, so its hash drifts daily. Prefer a superseded release,
        # whose assets are frozen. 1.14.2 is still the latest (needed for PHP
        # 8.6.1): if its hash stops matching, re-prefetch or move to 1.14.3.
        version = "1.14.2";

        src = fetchurl {
          url = "https://github.com/php/frankenphp/releases/download/v${finalAttrs.version}/frankenphp-linux-x86_64-gnu";
          hash = "sha256-wAKb9PfnncvKVXG34+MI2wBkyLnBtmxDMyfVjfjWQDo=";
        };

        dontUnpack = true;
        dontStrip = true;

        nativeBuildInputs = [autoPatchelfHook makeWrapper];
        buildInputs = [stdenv.cc.cc.lib];

        # Setting (not unsetting) the scan dir also shadows the one exported by the
        # nix php CLI wrapper, whose extension .so files the binary can't load.
        installPhase = ''
          runHook preInstall
          install -Dm755 $src $out/libexec/frankenphp
          makeWrapper $out/libexec/frankenphp $out/bin/frankenphp \
            --set PHP_INI_SCAN_DIR ${iniDir}
          runHook postInstall
        '';

        meta = {
          description = "Modern PHP app server built on Caddy (upstream prebuilt binary)";
          homepage = "https://frankenphp.dev";
          license = lib.licenses.mit;
          mainProgram = "frankenphp";
          platforms = ["x86_64-linux"];
          sourceProvenance = [lib.sourceTypes.binaryNativeCode];
        };
      })) {};
  };
}
