# gauge-web instrument cluster on the gaming host: dashboard for the LAN on
# http://<host>:8500, its BeamNG mod copied into the native build's user folder
{inputs, ...}: {
  flake.modules.nixos."integrations-beamng-gauge-web" = {config, ...}: {
    imports = [
      inputs.gauge-web.nixosModules.default
      inputs.hjem.nixosModules.default
    ];

    services.gauge-web = {
      enable = true;
      openFirewall = true;
    };

    # A copy, not a store symlink, so the game reads it like any other mod
    hjem.users.mantas = {
      enable = true;
      xdg.data.files."BeamNG/BeamNG.drive/current/mods/gaugeweb.zip" = {
        type = "copy";
        source = config.services.gauge-web.modPackage;
        # A build output: replace local edits instead of failing the switch
        # or leaving a .backup- copy in mods/ for the game to load
        clobber = true;
      };
    };
  };
}
