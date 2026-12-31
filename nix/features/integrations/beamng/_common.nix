# Token shared by every BeamNG module, imported by path so it loads once per host
{
  config,
  lib,
  ...
}: {
  # KEY=value file holding BEAMNG_TOKEN, readable at /run/agenix/beamng-env by
  # the coding agents' user; root's alone on hosts without one, where only
  # services load it
  age.secrets.beamng-env = {
    file = ../../../_lib/secrets/beamng-env.age;
    owner = lib.mkIf (config.users.users ? ai) "ai";
  };
}
