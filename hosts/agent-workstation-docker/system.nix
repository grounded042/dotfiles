{nixpkgs}: let
  localConfig = builtins.getEnv "WORKSTATION_DOCKER_LOCAL_CONFIG";
in
  nixpkgs.lib.nixosSystem {
    system = "aarch64-linux";
    modules =
      [
        ./default.nix
      ]
      ++ nixpkgs.lib.optional (localConfig != "") (/. + localConfig);
  }
