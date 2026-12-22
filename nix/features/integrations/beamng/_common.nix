# Token shared by every BeamNG module, imported by path so it loads once per host
{...}: {
  # KEY=value file holding BEAMNG_TOKEN, readable at /run/agenix/beamng-env
  age.secrets.beamng-env = {
    file = ../../../_lib/secrets/beamng-env.age;
    owner = "mantas";
  };
}
