let
  users = builtins.attrValues (import ./nix/_lib/users.nix).primary;

  systems = import ./nix/_lib/systems.nix;

  allSystems = builtins.attrValues systems;

  basePath = "nix/_lib/secrets";
in {
  "${basePath}/sat-base-url.age" = {
    publicKeys = users ++ allSystems;
    armor = true;
  };

  "${basePath}/sat-caddy-env.age" = {
    publicKeys = users ++ [systems.sat];
    armor = true;
  };

  "${basePath}/sat-network.age" = {
    publicKeys = users ++ [systems.sat];
    armor = true;
  };

  "${basePath}/dashboard-token.age" = {
    publicKeys = users ++ [systems.l4];
    armor = true;
  };

  "${basePath}/machines-token.age" = {
    publicKeys = users ++ allSystems;
    armor = true;
  };

  "${basePath}/machine-inspection-token.age" = {
    publicKeys = users ++ [systems.au systems.rt];
    armor = true;
  };

  "${basePath}/leases-token.age" = {
    publicKeys = users ++ [systems.pd];
    armor = true;
  };

  "${basePath}/backups-token.age" = {
    publicKeys = users ++ [systems.pd systems.l4 systems.mt systems.ix];
    armor = true;
  };

  "${basePath}/beamng-env.age" = {
    publicKeys = users ++ allSystems;
    armor = true;
  };
}
