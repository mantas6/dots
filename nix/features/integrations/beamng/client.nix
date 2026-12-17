# BeamNG MCP and game files, shared over the LAN behind one bearer token.
# Installs the token for scripting:
#
#   . /run/agenix/beamng-env
#   curl -H "Authorization: Bearer $BEAMNG_TOKEN" http://ix:29293/files/
#
# Unpacked mods are writable under /mods/; PUT creates parent dirs:
#
#   curl -T mod.lua -H "Authorization: Bearer $BEAMNG_TOKEN" http://ix:29293/mods/mymod/lua/ge/extensions/mymod.lua
{...}: {
  flake.modules.nixos."integrations-beamng-client" = {
    imports = [./_common.nix];
  };
}
