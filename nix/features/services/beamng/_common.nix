# Token shared by every BeamNG module, imported by path so it loads once per host
{config, ...}: let
  env = config.age.secrets.beamng-env.path;
in {
  # KEY=value file holding BEAMNG_TOKEN
  age.secrets.beamng-env = {
    file = ../../../_lib/secrets/beamng-env.age;
    owner = "mantas";
  };

  environment.variables.BEAMNG_URL = (import ./_vars.nix).url;
  environment.extraInit = ''
    if [ -r ${env} ]; then set -a; . ${env}; set +a; fi
  '';
}
