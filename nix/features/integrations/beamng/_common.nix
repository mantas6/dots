# Token shared by every BeamNG module, imported by path so it loads once per host
{config, ...}: let
  agent = (import ../../agents/t3code/v2/_vars.nix).user;
in {
  # KEY=value file holding BEAMNG_TOKEN, readable at /run/agenix/beamng-env.
  # Hosts that run coding agents under their own user hand it to that user
  age.secrets.beamng-env = {
    file = ../../../_lib/secrets/beamng-env.age;
    owner =
      if config.users.users ? ${agent}
      then agent
      else "mantas";
  };
}
