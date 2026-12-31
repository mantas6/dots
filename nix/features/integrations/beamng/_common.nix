# Token shared by every BeamNG module, imported by path so it loads once per host
{
  config,
  lib,
  ...
}: let
  agent = (import ../../agents/t3code/v2/_vars.nix).user;
in {
  # KEY=value file holding BEAMNG_TOKEN, readable at /run/agenix/beamng-env by
  # the coding agents' user; root's alone on hosts without one, where only
  # services load it
  age.secrets.beamng-env = {
    file = ../../../_lib/secrets/beamng-env.age;
    owner = lib.mkIf (config.users.users ? ${agent}) agent;
  };
}
