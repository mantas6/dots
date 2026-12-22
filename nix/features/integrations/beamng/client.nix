# BeamNG MCP and game files, shared over the LAN behind one bearer token.
# Installs the token for scripting:
#
#   . /run/agenix/beamng-env
#   curl -H "Authorization: Bearer $BEAMNG_TOKEN" http://ix:29293/files/
#
# The game's user folder is under /user/: logs (beamng.log), screenshots,
# levels and installed mods are read-only. Unpacked mods and vehicle configs
# are writable; PUT creates parent dirs, only unpacked mods can be deleted:
#
#   curl -H "Authorization: Bearer $BEAMNG_TOKEN" http://ix:29293/user/beamng.log
#   curl -T mod.lua -H "Authorization: Bearer $BEAMNG_TOKEN" http://ix:29293/user/mods/unpacked/mymod/lua/ge/extensions/mymod.lua
#   curl -T my.pc -H "Authorization: Bearer $BEAMNG_TOKEN" http://ix:29293/user/vehicles/etk800/my.pc
{...}: {
  flake.modules.nixos."integrations-beamng-client" = {
    imports = [./_common.nix];
  };
}
