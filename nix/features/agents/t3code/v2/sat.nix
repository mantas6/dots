# Lets agents look up machines with `sat machine`. The token is only allowed to
# inspect machines (ability: machine-inspection), as every agent can read it.
{...}: {
  flake.modules.nixos."agents-t3code-v2" = {config, ...}: let
    inherit (import ./_vars.nix) user;
    inherit (config.age) secrets;
  in {
    age.secrets = {
      sat-base-url = {
        file = ../../../../_lib/secrets/sat-base-url.age;
        owner = user;
      };
      machine-inspection-token = {
        file = ../../../../_lib/secrets/machine-inspection-token.age;
        owner = user;
      };
    };

    # Agents inherit the service's env
    systemd.services.t3code.environment = {
      SAT_URL_PATH = secrets.sat-base-url.path;
      SAT_TOKEN_PATH = secrets.machine-inspection-token.path;
    };
  };
}
