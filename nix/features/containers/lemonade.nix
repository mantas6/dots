# Lemonade: local image generation (and other models) on an AMD GPU, with a web
# UI, a model manager and an OpenAI-compatible API
{...}: {
  flake.modules.nixos."containers-lemonade" = {
    pkgs,
    config,
    ...
  }: let
    port = 13305;
    dataDir = "/var/lib/lemonade";

    # Defaults under Lemonade's own `config.json`, so that settings changed in
    # the UI or with `lemonade config set` still win
    defaults = (pkgs.formats.json {}).generate "lemonade-defaults.json" {
      # Unload models when idle or when GPU memory runs short, as other
      # services (e.g. Ollama) may share the GPU
      auto_evict = true;

      # Lemonade picks Vulkan by itself, which generates images slower. The
      # backend is downloaded on first use, in the version the image pins
      sdcpp.backend = "rocm";
    };
  in {
    virtualisation.oci-containers.containers.lemonade = {
      image = "ghcr.io/lemonade-sdk/lemonade-server:v2026.52.0";

      # The server refuses browsers that reach it under a name or address it
      # does not see as its own, so it needs the host's instead of a bridge's
      networks = ["host"];

      environment.LEMONADE_DEFAULTS_PATH = "/etc/lemonade/defaults.json";

      volumes = [
        "${defaults}:/etc/lemonade/defaults.json:ro"
        # Models, and the inference backends downloaded on first use
        "${dataDir}/cache:/opt/lemonade/.cache"
        "${dataDir}/config:/opt/lemonade/.config/lemonade"
      ];

      # ROCm compute (kfd) and render nodes. The container runs as an
      # unprivileged user, which needs the host's groups to open them
      devices = ["/dev/kfd" "/dev/dri"];
      extraOptions = [
        "--group-add=${toString config.users.groups.render.gid}"
        "--group-add=${toString config.users.groups.video.gid}"
      ];
    };

    # Owned by the user of the image
    systemd.tmpfiles.settings."10-lemonade" = {
      ${dataDir}.d.mode = "0755";
      "${dataDir}/cache".d = {
        user = "10001";
        mode = "0700";
      };
      "${dataDir}/config".d = {
        user = "10001";
        mode = "0700";
      };
    };

    networking.firewall.allowedTCPPorts = [port];
  };
}
