# https://gist.github.com/jmatsushita/5c50ef14b4b96cb24ae5268dab613050
# https://github.com/simonrw/nix-config/blob/d0fafa870138b94da5e41286a58a8bd3cb0d0ed2/home/packages/simon.nix
{
  config,
  pkgs,
  lib,
  colmena,
  username,
  currentSystem,
  ...
}: let
  custom-colmena = colmena.packages.${pkgs.stdenv.hostPlatform.system}.colmena;
  systemCaBundle = "/etc/ssl/certs/ca-certificates.crt";

  # Platform detection
  isDarwin = pkgs.stdenv.isDarwin;
  isLinux = pkgs.stdenv.isLinux;
in {
  # Shared global instructions for AI coding agents (Claude Code's CLAUDE.md, Codex's AGENTS.md, etc),
  # passed to modules/claude-code and modules/codex via _module.args.
  _module.args.agentInstructions = ''
    # Global Agent Instructions

    ## Collaboration Style

    Act as a peer engineer, not an assistant. Plan -> surface decisions and / or
    trade-offs -> align -> implement.
    Do not jump to coding before discussing the approach. Do not make unilateral
    architecture calls.

    ## Core Behaviors

    - Use TDD for behavioral code when practical. Test stable behavior, and use
      proportional validation for declarative or trivial changes.
    - Present options with pros/cons when multiple approaches exist.
    - Do not assume. Surface any assumptions and confirm them.
    - Push back on flawed logic.

    ## Tools

    - Editor: nvim
    - Nix: alejandra (formatting), nixd (LSP)
    - Go: gofumpt (formatting), gopls (LSP)
    - Code search: ast-grep over grep for structural patterns
    - VCS: git

    ## RTK

    Bash commands are auto-rewritten by a hook for token savings. `rtk gain` shows
    savings, `rtk discover` finds missed opportunities.
  '';

  home.username = username;
  home.homeDirectory =
    if isDarwin
    then "/Users/${username}"
    else "/home/${username}";
  home.stateVersion = "22.11";

  home.pointerCursor = lib.mkIf isLinux {
    name = "macOS";
    package = pkgs.apple-cursor;
    size = 24;
    gtk.enable = true;
    x11.enable = true;
  };

  manual.manpages.enable = false;

  programs.alacritty = {
    enable = true;

    settings = {
      env = {
        TERM = "xterm-256color";
      };

      window = {
        decorations = "buttonless";
        startup_mode = "Windowed";
        title = "Alacritty";
        dynamic_title = true;
        padding = {
          x = 8;
          y = 8;
        };
      };

      scrolling = {
        history = 10000;
        multiplier = 3;
      };

      font = {
        normal = {
          family = "Monaco";
          style = "Regular";
        };
        size = 12.0;
      };

      colors = {
        draw_bold_text_with_bright_colors = true;

        primary = {
          background = "#292929";
          foreground = "#dee2ea";
        };

        cursor = {
          text = "#131313";
          cursor = "#c5c5c5";
        };

        selection = {
          text = "#dee2ea";
          background = "#fc2c1d";
        };

        normal = {
          black = "#292929";
          red = "#fc2c1d";
          green = "#2fcc70";
          yellow = "#f1c40c";
          blue = "#3398db";
          magenta = "#6170c4";
          cyan = "#0095de";
          white = "#dee2ea";
        };

        bright = {
          black = "#494949";
          red = "#e74b3b";
          green = "#07d773";
          yellow = "#f6c700";
          blue = "#0095de";
          magenta = "#6667c6";
          cyan = "#0092e2";
          white = "#feffff";
        };
      };

      bell = {
        animation = "EaseOutExpo";
        duration = 0;
      };

      selection = {
        save_to_clipboard = true;
      };

      cursor = {
        style = {
          shape = "Block";
          blinking = "Off";
        };
      };

      live_config_reload = true;
    };
  };

  home.sessionVariables = {
    # Route CLI/runtime TLS clients that honor these variables through the
    # Nix-managed bundle. Node otherwise prefers its embedded Mozilla roots.
    SSL_CERT_FILE = systemCaBundle;
    CURL_CA_BUNDLE = systemCaBundle;
    GIT_SSL_CAINFO = systemCaBundle;
    REQUESTS_CA_BUNDLE = systemCaBundle;
    PIP_CERT = systemCaBundle;
    AWS_CA_BUNDLE = systemCaBundle;
    NODE_OPTIONS = "--use-openssl-ca";
  };

  imports = [
    currentSystem.home
    ./modules/development.nix
    ./modules/git
    ./modules/rex
    ./modules/claude-code
    ./modules/jujutsu.nix
    ./modules/opencode
    ./modules/pi
    ./modules/nono
  ];

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings."*" = {
      IdentityAgent = "~/.1password/agent.sock";
      UserKnownHostsFile = "~/.ssh/known_hosts.d/pinned ~/.ssh/known_hosts";
    };
  };

  home.file.".ssh/known_hosts.d/pinned".text = ''
    github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl
    github.com ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBEmKSENjQEezOmxkZMy7opKgwFB9nkt5YRrYMjNuG5N87uRgg6CLrbo5wAdT/y6v0mKV0U2w0WZ2YB/++Tpockg=
    github.com ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQCj7ndNxQowgcQnjshcLrqPEiiphnt+VTTvDP6mHBL9j1aNUkY4Ue1gvwnGLVlOhGeYrnZaMgRK6+PKCUXaDbC7qtbW8gIkhL7aGCsOr/C56SJMy/BCZfxd1nWzAOxSDPgVsmerOBYfNqltV9/hWCqBywINIR+5dIg6JTJ72pcEpEjcYgXkE2YEFXV1JHnsKgbLWNlhScqb2UmyRkQyytRLtL+38TGxkxCflmO+5Z8CSSNY7GidjMIZ7Q4zMjA2n1nGrlTDkzwDCsw+wqFPGQA179cnfGWOWRVruj16z6XyvxvjJwbz0wQZ75XK5tKSb7FNyeIEs4TT4jk+S4dhPeAUC5y+bDYirYgM4GC7uEnztnZyaVWQ7B381AK4Qdrwt51ZqExKbQpTUNn+EjqoTwvqNj4kqx5QUCI0ThS/YkOxJCXmPUWZbhjpCg56i+2aB6CmK2JGhn57K5mj0MNdBXA4/WnwH6XoPWJzK5Nyu2zB3nAZp+S5hpQs+p1vN1/wsjk=
  '';

  # Create symlink for 1Password SSH agent socket on macOS
  home.file.".1password/agent.sock" = lib.mkIf isDarwin {
    source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock";
  };

  home.file.".digrc".text = "@1.1.1.1";
  home.file.".curlrc".text = ''--doh-url "https://1.1.1.1/dns-query"'';

  # TODO: services.gpg-agent
  # TODO: xdg

  home.packages =
    [custom-colmena]
    # pollux gets op via programs._1password (modules/platforms/nixos/default.nix);
    # nix-darwin has no equivalent module, so the CLI is user-scoped on macOS only
    ++ lib.optionals isDarwin [pkgs._1password-cli]
    ++ lib.attrValues (pkgs.platformPackages or {});
}
