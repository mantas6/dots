# Ollama served on the network. Shared by `services-ollama-cpu` and
# `services-ollama-rocm`, which pick the package
{...}: {
  services.ollama = {
    enable = true;
    host = "0.0.0.0";
    openFirewall = true;
  };

  # Survive OOM kills (e.g. loading two models at once): keep the server
  # alive when only a runner is killed, and restart it if it dies itself
  systemd.services.ollama.serviceConfig = {
    OOMPolicy = "continue";
    Restart = "always";
    RestartSec = "5s";
  };
}
