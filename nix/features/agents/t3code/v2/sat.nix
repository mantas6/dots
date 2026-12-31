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

    # sat's default locations rather than SAT_*_PATH, so it works without the
    # service's env. Links to the decrypted files, which stay out of the store
    hjem.users.${user}.files = {
      ".local/state/sat/url".source = secrets.sat-base-url.path;
      ".local/state/sat/token".source = secrets.machine-inspection-token.path;
    };
  };
}
