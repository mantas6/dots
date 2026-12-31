# BeamNG MCP server and scripting token for Hermes
{...}: {
  flake.modules.nixos."integrations-beamng-hermes-client" = {config, ...}: let
    inherit (import ./_vars.nix) url;
  in {
    # KEY=value file holding BEAMNG_TOKEN, loaded as root
    age.secrets.beamng-env.file = ../../../_lib/secrets/beamng-env.age;

    services.hermes-agent = {
      # BEAMNG_TOKEN and BEAMNG_URL land in Hermes' env
      environmentFiles = [config.age.secrets.beamng-env.path];
      environment.BEAMNG_URL = url;

      # Expanded from that env, keeping the token out of the store
      mcpServers.beamng = {
        # Path is BeamNG's, the proxy passes it through unchanged
        url = "${url}/mcp";
        headers.Authorization = "Bearer \${BEAMNG_TOKEN}";
      };

      # Let terminal and code execution reach the API, game files and the
      # writable user folder ($BEAMNG_URL/user/: logs, mods, vehicles)
      settings.terminal.env_passthrough = ["BEAMNG_TOKEN" "BEAMNG_URL"];
    };
  };
}
