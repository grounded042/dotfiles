{basecamp, ...}: {
  imports = [
    basecamp.darwinModules.default
    ../../modules/platforms/darwin/agent-workstation.nix
  ];

  services.basecamp.enable = true;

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
