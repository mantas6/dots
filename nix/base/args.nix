{
  inputs,
  self,
  ...
}: {
  flake.modules.nixos.base = {pkgs, ...}: {
    imports = [
      inputs.disko.nixosModules.disko
      inputs.agenix.nixosModules.default
      inputs.hjem.nixosModules.default
    ];

    _module.args = {
      inherit inputs self;
      pkgs-unstable = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
    };
  };
}
