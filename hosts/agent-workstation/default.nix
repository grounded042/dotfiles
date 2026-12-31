{pkgs, ...}: let
  codex = pkgs.callPackage ../../packages/codex {};
  blender = pkgs.blender.override {
    manifold = pkgs.manifold.overrideAttrs (old:
      pkgs.lib.optionalAttrs (old.version == "3.5.0") {
        # Backport the upstream fix for the macOS normals test crash.
        patches =
          (old.patches or [])
          ++ [
            (pkgs.fetchpatch {
              url = "https://github.com/elalish/manifold/commit/d3d2b513843602fd09d7c22b6ba68df2bacd4d8e.patch";
              hash = "sha256-1Gu6fo0NbgD1l8nTudrQ7VnY95X5y23W56KZwLYExZQ=";
            })
          ];
      });
  };
in {
  nixpkgs.hostPlatform = "aarch64-darwin";
  nix.settings.experimental-features = ["nix-command" "flakes"];

  networking.hostName = "agent-workstation";
  system.primaryUser = "agent";
  system.stateVersion = 6;
  users.users.agent.home = "/Users/agent";
  security.sudo.extraConfig = ''
    agent ALL=(ALL:ALL) NOPASSWD: ALL
  '';

  homebrew = {
    enable = true;
    casks = ["google-chrome" "ghostty"];
  };

  # Only guest defaults belong here. Codex can still write its own user config and sessions.
  environment.etc."codex/config.toml".source = (pkgs.formats.toml {}).generate "agent-codex.toml" {
    model = "gpt-6.2-sol";
    model_reasoning_effort = "high";
    cli_auth_credentials_store = "file";
    features.daemon_auto_start = false;
    forced_login_method = "chatgpt";
    approval_policy = "never";
    sandbox_mode = "danger-full-access";
    history.persistence = "save-all";
    check_for_update_on_startup = false;
    tui = {
      copy_on_select = "never";
      fullscreen_transcript = false;
    };
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "workstation-backup";
    sharedModules = [
      ../../modules/development.nix
      ../../modules/rex
    ];
    users.agent = {config, ...}: let
      inherit (config.home) homeDirectory;
    in {
      home.stateVersion = "26.05";
      home.packages = [
        blender
        codex
        pkgs.docker-buildx
        pkgs.docker-client
        pkgs.docker-compose
        pkgs.git-lfs
        pkgs.swiftlint
      ];
      home.file.".codex/AGENTS.md".source = ./agent-context.md;
      home.file.".docker/cli-plugins/docker-compose".source = "${pkgs.docker-compose}/libexec/docker/cli-plugins/docker-compose";
      home.file.".docker/cli-plugins/docker-buildx".source = "${pkgs.docker-buildx}/libexec/docker/cli-plugins/docker-buildx";
      programs.git = {
        includes = [{path = "${config.xdg.configHome}/git/identity";}];
        settings = {
          user = {
            useConfigOnly = true;
            signingkey = "${homeDirectory}/.ssh/github-signing";
          };
          gpg.ssh.allowedSignersFile = "${config.xdg.configHome}/git/allowed_signers";
          commit.gpgsign = true;
          tag.gpgsign = true;
        };
      };
      home.file.".ssh/config".text = ''
        Include ~/.ssh/config.d/*

        Host github.com
          User git
          IdentityFile ~/.ssh/github-auth
          IdentitiesOnly yes

        Host *
          ForwardAgent no
      '';
    };
  };
}
