# BeamNG MCP and game files, shared over the LAN behind one bearer token.
# Installs the token for scripting:
#
#   . /run/agenix/beamng-env
#   curl -H "Authorization: Bearer $BEAMNG_TOKEN" http://ix:29293/files/
#
# The game's user folder is writable under /user/, apart from its settings,
# temp and knownFiles.json; PUT creates parent dirs:
#
#   curl -H "Authorization: Bearer $BEAMNG_TOKEN" http://ix:29293/user/beamng.log
#   curl -T mod.lua -H "Authorization: Bearer $BEAMNG_TOKEN" http://ix:29293/user/mods/unpacked/mymod/lua/ge/extensions/mymod.lua
#   curl -T my.pc -H "Authorization: Bearer $BEAMNG_TOKEN" http://ix:29293/user/vehicles/etk800/my.pc
{...}: {
  flake.modules.nixos."integrations-beamng-client" = {
    age.secrets.beamng-env = {
      file = ../../../_lib/secrets/beamng-env.age;
      owner = "mantas";
    };
  };
}
