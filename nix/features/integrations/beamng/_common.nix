# Token shared by every BeamNG module, imported by path so it loads once per host
{
  config,
  lib,
  ...
}: let
  agent = (import ../../agents/t3code/v2/_vars.nix).user;
  # Hosts that run coding agents under their own user let it read the token too
  hasAgent = config.users.groups ? ${agent};
in {
  # KEY=value file holding BEAMNG_TOKEN, readable at /run/agenix/beamng-env
  age.secrets.beamng-env = {
    file = ../../../_lib/secrets/beamng-env.age;
    owner = "mantas";
    group = lib.mkIf hasAgent agent;
    mode = lib.mkIf hasAgent "0440";
  };
}
