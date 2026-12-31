{...}: {
  perSystem = {
    pkgs,
    inputs',
    ...
  }: let
    rev = "665a8d4a3a6287d5ccdd0538cc3b61740c444dc9";
    shortRev = builtins.substring 0 7 rev;
    goPkgs = inputs'.nixpkgs-unstable.legacyPackages;
  in {
    packages.mcal = goPkgs.buildGoModule {
      pname = "mcal";
      version = "0-unstable-${shortRev}";

      src = pkgs.fetchFromGitHub {
        owner = "mantas6";
        repo = "mcal";
        inherit rev;
        hash = "sha256-tx17AORG1rLgNpk4zG7NBeEAJI0CE043CXaDsMvyAJY=";
      };

      vendorHash = null;

      meta = {
        description = "Calendar with Lithuanian public holidays";
        homepage = "https://github.com/mantas6/mcal";
        mainProgram = "mcal";
      };
    };
  };
}
