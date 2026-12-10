# BeamNG MCP and game files, shared over the LAN behind one bearer token.
# Installs the token for scripting:
#
#   . /run/agenix/beamng-env
#   curl -H "Authorization: Bearer $BEAMNG_TOKEN" http://ix:29293/files/
{...}: {
  flake.modules.nixos."integrations-beamng-client" = {
    imports = [./_common.nix];
  };
}
