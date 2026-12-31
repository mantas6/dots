# Lets Hermes look up machines with `sat machine`, using a token that is only
# allowed to inspect them (ability: machine-inspection)
{...}: {
  flake.modules.nixos."services-hermes" = {config, ...}: let
    inherit (config.services.hermes-agent) user;
    inherit (config.age) secrets;
  in {
    age.secrets = {
      sat-base-url = {
        file = ../../../_lib/secrets/sat-base-url.age;
        owner = user;
      };
      machine-inspection-token = {
        file = ../../../_lib/secrets/machine-inspection-token.age;
        owner = user;
      };
    };

    services.hermes-agent = {
      environment = {
        SAT_URL_PATH = secrets.sat-base-url.path;
        SAT_TOKEN_PATH = secrets.machine-inspection-token.path;
      };

      # Always part of the system prompt
      settings.agent.environment_hint = "To learn the hardware config of a system (CPU, GPU, memory, disks, network), use the machines API through the `sat` CLI in the terminal: `sat machine list` for names, `sat machine show <name> --json` for everything the machine reported.";
    };
  };
}
