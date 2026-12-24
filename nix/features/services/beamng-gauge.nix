# gauge-web instrument cluster for BeamNG.drive on the gaming host: dashboard
# for the LAN on http://<host>:8500, its mod copied into the game's user folder
{inputs, ...}: {
  flake.modules.nixos."services-beamng-gauge" = {config, ...}: {
    imports = [
      inputs.beamng.nixosModules.gauge-web
      # The key lets several features import it, loading it once per host
      {
        key = "hjem";
        imports = [inputs.hjem.nixosModules.default];
      }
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
