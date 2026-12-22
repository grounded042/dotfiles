{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.agentWorkstation;
  launcher = pkgs.writeShellApplication {
    name = "agent-workstation";
    runtimeInputs = [pkgs.tart];
    runtimeEnv = {
      WORKSTATION_VOLUME = cfg.volumeMount;
      WORKSTATION_BRIDGE = cfg.bridgeInterface;
      WORKSTATION_CPU = toString cfg.cpuCount;
      WORKSTATION_MEMORY_MIB = toString cfg.memoryMiB;
      WORKSTATION_DOCKER_CPU = toString cfg.dockerCpuCount;
      WORKSTATION_DOCKER_MEMORY_MIB = toString cfg.dockerMemoryMiB;
      WORKSTATION_DOCKER_DISK_GB = toString cfg.dockerDiskSizeGB;
      WORKSTATION_DOTFILES = cfg.dotfilesPath;
      WORKSTATION_LINUX_BUILDER = cfg.linuxBuilder;
    };
    text = builtins.readFile ../../../agent-workstation/host.sh;
  };
in {
  options.programs.agentWorkstation = {
    enable = lib.mkEnableOption "on-demand Tart tooling for the macOS agent workstation";

    volumeMount = lib.mkOption {
      type = lib.types.strMatching "/Volumes/[^/]+";
      description = "Mount point of the APFS volume that stores the workstation and its golden image.";
      example = "/Volumes/AgentStorage";
    };

    bridgeInterface = lib.mkOption {
      type = lib.types.strMatching "en[0-9]+";
      description = "Dedicated Ethernet interface connected to the Agent VLAN.";
      example = "en5";
    };

    cpuCount = lib.mkOption {
      type = lib.types.ints.positive;
      default = 6;
      description = "Number of vCPUs for the golden image and new workstation clones.";
    };

    memoryMiB = lib.mkOption {
      type = lib.types.ints.positive;
      default = 8192;
      description = "Memory in MiB for the golden image and new workstation clones.";
    };

    dockerCpuCount = lib.mkOption {
      type = lib.types.ints.positive;
      default = 4;
      description = "Number of vCPUs for the Linux Docker Engine VM.";
    };

    dockerMemoryMiB = lib.mkOption {
      type = lib.types.ints.positive;
      default = 8192;
      description = "Memory in MiB for the Linux Docker Engine VM.";
    };

    dockerDiskSizeGB = lib.mkOption {
      type = lib.types.ints.positive;
      default = 80;
      description = "Virtual disk size in GB for the Linux Docker Engine VM.";
    };

    dotfilesPath = lib.mkOption {
      type = lib.types.strMatching "/.*";
      default = "/Users/${config.system.primaryUser}/code/dotfiles";
      defaultText = lib.literalExpression ''"/Users/''${config.system.primaryUser}/code/dotfiles"'';
      description = "Local dotfiles flake checkout used to build the NixOS Docker Engine image.";
    };

    linuxBuilder = lib.mkOption {
      type = lib.types.str;
      default = "ssh-ng://builder@basecamp-linux-builder aarch64-linux /var/db/basecamp-linux-builder/client_ed25519 1 1 - -";
      description = "Optional Nix remote builder specification for building the aarch64-linux Docker VM image.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.system.primaryUser != null && config.system.primaryUser != "";
        message = "programs.agentWorkstation requires system.primaryUser to be set.";
      }
    ];

    environment.systemPackages = [launcher];

    # Allow the workstation launcher to bring up the dedicated bridge link without prompting.
    security.sudo.extraConfig = ''
      ${config.system.primaryUser} ALL=(root) NOPASSWD: /sbin/ifconfig ${cfg.bridgeInterface} up
    '';
  };
}
