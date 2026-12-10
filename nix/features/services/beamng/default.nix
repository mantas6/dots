# BeamNG MCP and game files, shared over the LAN behind one bearer token.
# Exports BEAMNG_TOKEN and BEAMNG_URL in shells for scripting:
#
#   curl -H "Authorization: Bearer $BEAMNG_TOKEN" "$BEAMNG_URL/files/"
{...}: {
  flake.modules.nixos."services-beamng" = {
    imports = [./_common.nix];
  };
}
