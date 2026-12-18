{
  darwin,
  home-manager,
  nixpkgs,
}: let
  localConfig = builtins.getEnv "WORKSTATION_LOCAL_CONFIG";
in
  darwin.lib.darwinSystem {
    modules =
      [
        home-manager.darwinModules.home-manager
        {nixpkgs.pkgs = nixpkgs.legacyPackages.aarch64-darwin;}
        ./default.nix
      ]
      ++ nixpkgs.lib.optional (localConfig != "") (/. + localConfig);
  }
