# https://gist.github.com/jmatsushita/5c50ef14b4b96cb24ae5268dab613050
# https://github.com/malob/nixpkgs/blob/master/flake.nix
{
  description = "Jon Carl's cross-platform dotfiles";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    nixpkgs-darwin.url = "github:nixos/nixpkgs/nixpkgs-26.05-darwin";
    # nono moves fast and isn't backported to the stable channel yet;
    # pull it from unstable rather than waiting on the release branch.
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
    darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    basecamp.url = "git+ssh://git@github.com/grounded042/basecamp.git?rev=3906de67d54d309e03d0c61606afb90dd018fbf8";

    agenix.url = "github:ryantm/agenix";
    colmena.url = "github:zhaofengli/colmena";

    quickshell.url = "git+https://git.outfoxxed.me/quickshell/quickshell?rev=9b0f339b19057f4731bf3b48293307d7ef241671";

    hyprland.url = "github:hyprwm/Hyprland/v0.57.2";

    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Keep rex-rune's own nixpkgs pin so its Cachix binary cache hits cleanly.
    rex-rune.url = "github:shuv1337/rex-rune/v0.25.1";
  };

  outputs = {
    self,
    darwin,
    nixpkgs,
    home-manager,
    agenix,
    colmena,
    quickshell,
    hyprland,
    rex,
    rex-rune,
    ...
  } @ inputs: let
    inherit (darwin.lib) darwinSystem;
    inherit (nixpkgs.lib) nixosSystem;

    mkConfigurations = {currentSystem ? import ./current_system.nix}: let
      username =
        if currentSystem ? username && currentSystem.username != null && currentSystem.username != ""
        then currentSystem.username
        else throw "Username not configured or empty in current_system.nix";

      # Host definitions
      hosts = {
        "pollux" = {
          platform = "nixos";
          system = "x86_64-linux";
        };
        "joncarl-macbook" = {
          platform = "darwin";
          system = "aarch64-darwin";
        };
        "joncarl-mini" = {
          platform = "darwin";
          system = "aarch64-darwin";
        };
      };

      # Helper to create configurations based on platform
      mkHost = hostname: hostConfig: let
        system = hostConfig.system;
        platform = hostConfig.platform;

        pkgsSrc =
          if platform == "darwin"
          then inputs.nixpkgs-darwin
          else inputs.nixpkgs;
        pkgs = import pkgsSrc {
          inherit system;
          config.allowUnfree = true;
          overlays = [
            self.overlays.default
            (import ./modules/platforms/${platform}/overlay.nix)
          ];
        };

        # Common configuration shared between platforms
        commonConfig = {
          inherit system;
          inherit pkgs;

          specialArgs = {
            inherit username hyprland rex rex-rune currentSystem hostname;
            inherit (inputs) basecamp;
          };
          modules = [
            ./hosts/${hostname}
            ./modules/platforms/${platform}
            ./modules/codex
            currentSystem.configuration
            (
              if platform == "darwin"
              then home-manager.darwinModules.home-manager
              else home-manager.nixosModules.home-manager
            )
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                backupFileExtension = "backup";
                extraSpecialArgs = {inherit colmena quickshell hyprland username currentSystem;};
                users.${username} = import ./home.nix;
                sharedModules = [agenix.homeManagerModules.age];
              };
              environment.systemPackages = [agenix.packages.${system}.default];
            }
          ];
        };
      in {
        name = hostname;
        value =
          if platform == "darwin"
          then darwinSystem commonConfig
          else nixosSystem commonConfig;
      };

      # Separate by platform
      darwinHosts = nixpkgs.lib.filterAttrs (_: config: config.platform == "darwin") hosts;
      nixosHosts = nixpkgs.lib.filterAttrs (_: config: config.platform == "nixos") hosts;
    in {
      darwinConfigurations =
        nixpkgs.lib.mapAttrs' mkHost darwinHosts
        // {
          agent-workstation = import ./hosts/agent-workstation/system.nix {
            inherit darwin home-manager;
            nixpkgs = inputs.nixpkgs-darwin;
          };
        };
      nixosConfigurations =
        nixpkgs.lib.mapAttrs' mkHost nixosHosts
        // {
          agent-workstation-docker = import ./hosts/agent-workstation-docker/system.nix {
            inherit nixpkgs;
          };
        };
    };
  in
    (mkConfigurations {})
    // {
      lib.mkConfigurations = mkConfigurations;

      overlays.default = final: prev: {
        claude-code = prev.callPackage (self + "/packages/claude-code/package.nix") {};
        codex = prev.callPackage (self + "/packages/codex") {};
        opencode = prev.callPackage (self + "/packages/opencode") {};
        opencode-dcp = prev.callPackage (self + "/packages/opencode-dcp") {};
        nativebar = prev.callPackage (self + "/packages/nativebar") {};
        screen-corners = prev.callPackage (self + "/packages/screencorners") {};
        pi = prev.callPackage (self + "/packages/pi") {};
        rtk = prev.callPackage (self + "/packages/rtk") {};
        benchup = prev.callPackage (self + "/packages/benchup") {};
        nono =
          (import inputs.nixpkgs-unstable {
            inherit (final) system;
            config.allowUnfree = true;
          }).nono;
        direnv = prev.direnv.overrideAttrs (oldAttrs: {
          doCheck = false;
        });
        # nix-2.31 functional tests fail on macOS (nixpkgs 25.11 issue);
        # override in the overlay so all dependents (niv, nixd, etc.) use the patched version
        nix = prev.nix.overrideAttrs (_: {doCheck = false;});
      };
    };
}
