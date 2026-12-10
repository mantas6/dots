{inputs, ...}: {
  flake.modules.nixos."services-hermes" = {
    self,
    config,
    pkgs,
    pkgs-unstable,
    ...
  }: {
    imports = [
      inputs.hermes-agent.nixosModules.default
    ];

    services.hermes-agent = {
      enable = true;
      environmentFiles = ["/var/lib/hermes/env"];

      authFile = "/var/lib/hermes/auth.json";
      # authFileForceOverwrite = true; # overwrite on every activation

      addToSystemPackages = true;

      extraDependencyGroups = ["messaging" "voice"];

      # Timed session resets are opt-in since Hermes removed the core policy.
      extraPlugins = [
        (pkgs-unstable.fetchFromGitHub {
          name = "hermes-session-reset-policy";
          owner = "fastfinge";
          repo = "hermes-session-reset-policy";
          # Skip slash commands so /new after an idle boundary resets only once.
          rev = "48391fb352f8546ea1fb4fa80490653c285f5063";
          hash = "sha256-sEoSnALK1CdJ4N9sFC/tMvMuP4z/0lLE7x9YFOWEynw=";
        })
      ];

      settings = {
        plugins.enabled = ["hermes-session-reset-policy"];

        model = {
          default = "openai/gpt-6.2-sol";
          provider = "openai-codex";
        };

        # Migrated PM Chromium is a generic Linux binary and fails on NixOS.
        browser.executable_path = "${pkgs-unstable.chromium}/bin/chromium";

        # Codex native search cannot extract pages. Keep search autodetection,
        # but use Parallel's anonymous, rate-limited free tier for extraction.
        web = {
          extract_backend = "parallel";
          provider_tier.parallel = "free";
        };

        agent = {
          reasoning_effort = "medium";
        };

        approvals = {
          mode = "off";
          cron_mode = "approve";
        };

        session_reset = {
          mode = "idle";
          # Reset on the first user message after 4 hours of inactivity.
          idle_minutes = 60 * 4;
        };

        # Discord voice channels transcribe speech with local faster-whisper.
        # Inbound voice messages stay untranscribed via gateway.json below.
        stt = {
          enabled = true;
          provider = "local";
        };
      };

      extraPackages = with pkgs-unstable; [
        self.packages.${pkgs.stdenv.hostPlatform.system}.sat

        # python313
        # python313Packages.pip

        coreutils
        gawk
        git
        curl
        wget
        jq
        file
        which
        tree
        unzip
        zip
        ripgrep
        fd
        uv

        python3
        sqlite
        cloudflared

        imagemagick
        exiftool
        ffmpeg

        python313Packages.edge-tts
        openai-whisper
        sox
        espeak-ng
        yt-dlp
        caddy
        gh

        chromium
        nodejs_24
        pnpm
      ];
    };

    # Discord voice loads libopus via ctypes.util.find_library, which only
    # finds it on NixOS through LD_LIBRARY_PATH set at process start.
    systemd.services.hermes-agent.environment.LD_LIBRARY_PATH =
      pkgs.lib.makeLibraryPath [pkgs.libopus];

    # The gateway's flat stt_enabled key overrides stt.enabled for inbound
    # voice messages only, so Telegram voice notes reach the model as audio
    # files. config.yaml cannot set it; only the legacy gateway.json can.
    systemd.tmpfiles.rules = [
      "L+ ${config.services.hermes-agent.stateDir}/.hermes/gateway.json - - - - ${
        pkgs.writeText "hermes-gateway.json" (builtins.toJSON {stt_enabled = false;})
      }"
    ];
  };
}
