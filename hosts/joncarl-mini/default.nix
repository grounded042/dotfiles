{
  basecamp,
  config,
  hostname,
  lib,
  pkgs,
  username,
  ...
}: let
  linuxBuilder = "ssh-ng://builder@basecamp-linux-builder aarch64-linux /var/db/basecamp-linux-builder/client_ed25519 1 1 - -";
  gitSshCommand = "/usr/bin/sudo -n -H -u ${lib.escapeShellArg username} -- /usr/bin/ssh";
  tailscaledConfig = pkgs.writeText "tailscaled.json" (builtins.toJSON {
    version = "alpha0";
    hostname = "jons-mac-mini";
    locked = false;
  });

  darwinRebuildMini = pkgs.writeShellScriptBin "darwin-rebuild-mini" ''
    set -euo pipefail

    keep_generations=3

    usage() {
      cat >&2 <<'EOF'
    usage: darwin-rebuild-mini {build|switch|check|...} [--no-gc] [darwin-rebuild args...]

    Runs darwin-rebuild as root with the Basecamp aarch64-linux builder override.
    Defaults to --flake /Users/${username}/code/dotfiles#${hostname} unless --flake or --no-flake is passed.
    After a successful switch, prunes system generations to the last 3 and runs nix-collect-garbage (skip with --no-gc).
    EOF
    }

    if [ "$#" -eq 0 ]; then
      usage
      exit 2
    fi

    case "$1" in
      -h|--help)
        usage
        exit 0
        ;;
    esac

    if [ "$(/usr/bin/id -u)" -ne 0 ]; then
      exec /usr/bin/sudo -- "$0" "$@"
    fi

    run_gc=1
    is_switch=0
    has_flake_arg=0
    args=()
    skip=0
    for arg in "$@"; do
      if [ "$skip" -gt 0 ]; then
        args+=("$arg")
        skip=$((skip - 1))
        continue
      fi
      case "$arg" in
        --no-gc)
          run_gc=0
          continue
          ;;
        --flake|--no-flake)
          has_flake_arg=1
          args+=("$arg")
          if [ "$arg" = "--flake" ]; then
            skip=1
          fi
          ;;
        --arg|--argstr|--option|--override-input)
          args+=("$arg")
          skip=2
          ;;
        --max-jobs|-j|--cores|-I|--switch-generation|-G|--profile-name|-p|--substituters|--log-format|--update-input)
          args+=("$arg")
          skip=1
          ;;
        switch)
          is_switch=1
          args+=("$arg")
          ;;
        *)
          args+=("$arg")
          ;;
      esac
    done

    if [ "''${#args[@]}" -eq 0 ]; then
      usage
      exit 2
    fi

    cmd=(
      /run/current-system/sw/bin/darwin-rebuild
      "''${args[@]}"
      --impure
      --option builders ${lib.escapeShellArg linuxBuilder}
    )
    if [ "$has_flake_arg" -eq 0 ]; then
      cmd+=(--flake "/Users/${username}/code/dotfiles#${hostname}")
    fi

    # Use the invoking user's SSH config and agent for private flake inputs.
    if [ "''${SUDO_USER:-}" = ${lib.escapeShellArg username} ] && [ -z "''${GIT_SSH_COMMAND:-}" ]; then
      export GIT_SSH_COMMAND=${lib.escapeShellArg gitSshCommand}
    fi

    "''${cmd[@]}"

    if [ "$is_switch" -eq 1 ] && [ "$run_gc" -eq 1 ]; then
      echo "pruning old system generations (keeping last $keep_generations) and running garbage collection..." >&2
      HOME=~root NIX_REMOTE="''${NIX_REMOTE:-daemon}" \
        /nix/var/nix/profiles/default/bin/nix-env \
        -p /nix/var/nix/profiles/system \
        --delete-generations "+$keep_generations"
      HOME=~root NIX_REMOTE="''${NIX_REMOTE:-daemon}" \
        /nix/var/nix/profiles/default/bin/nix-collect-garbage
    fi
  '';
in {
  imports = [
    basecamp.darwinModules.default
    basecamp.darwinModules.linux-builder
    ../../modules/platforms/darwin/agent-workstation.nix
  ];

  services.basecamp = {
    enable = true;
    allowStanding = true;
    tartStorage.mountPoint = "/Volumes/Basecamp";
    linuxBuilder.enable = true;
  };

  services.tailscale = {
    enable = true;
    overrideLocalDns = false;
  };

  launchd.daemons.tailscaled = {
    command = lib.mkForce "${lib.getExe' config.services.tailscale.package "tailscaled"} --config=${tailscaledConfig}";
    environment.TS_PERMIT_CERT_UID = "basecamp";
  };

  environment.systemPackages = [darwinRebuildMini];

  networking.hostName = "joncarl-mini";

  nix.enable = false;

  system.defaults.CustomUserPreferences."com.apple.SoftwareUpdate" = {
    AutomaticCheckEnabled = true;
    AutomaticDownload = true;
    AutomaticallyInstallMacOSUpdates = false;
    ConfigDataInstall = true;
    CriticalUpdateInstall = true;
  };
}
