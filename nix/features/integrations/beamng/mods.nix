# BeamNG mods from github:mantas6/beamng, copied into the game's user folder.
# The gauge-web mod comes with services-beamng-gauge, which sets its port.
{inputs, ...}: {
  flake.modules.nixos."integrations-beamng-mods" = {
    lib,
    pkgs,
    ...
  }: let
    mods = ["describe" "small_fueltanks"];
    packages = inputs.beamng.packages.${pkgs.stdenv.hostPlatform.system};
  in {
    imports = [
      # The key lets several features import it, loading it once per host
      {
        key = "hjem";
        imports = [inputs.hjem.nixosModules.default];
      }
    ];

    # Copies, not store symlinks, so the game reads them like any other mod
    hjem.users.mantas = {
      enable = true;
      xdg.data.files = lib.listToAttrs (map (name:
        lib.nameValuePair "BeamNG/BeamNG.drive/current/mods/${name}.zip" {
          type = "copy";
          source = packages."mod-${name}";
          # A build output: replace local edits instead of failing the switch
          # or leaving a .backup- copy in mods/ for the game to load
          clobber = true;
        })
      mods);
    };
  };
}
