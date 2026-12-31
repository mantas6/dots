# Same token as integrations-beamng-client, for hosts where coding agents run
# under their own user
{...}: {
  flake.modules.nixos."integrations-beamng-agent-client" = {
    age.secrets.beamng-env = {
      file = ../../../_lib/secrets/beamng-env.age;
      owner = "ai";
    };
  };
}
