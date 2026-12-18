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
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [launcher];
  };
}
