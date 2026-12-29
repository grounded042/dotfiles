{ config, lib, pkgs, username, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  networking.hostName = "pollux";
  time.timeZone = "America/Denver";

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.efi.efiSysMountPoint = "/boot";
  # Show the NixOS/Windows boot menu and wait for an explicit selection.
  boot.loader.timeout = null;
  boot.loader.systemd-boot.consoleMode = "max";  # Force menu to show

  # NixOS 26.05's current 6.18 LTS kernel line; flake updates track patches.
  boot.kernelPackages = pkgs.linuxPackages_6_18;

  services.xserver.videoDrivers = [ "amdgpu" ];

  # 1Password uses Secret Service to persist account MFA authorization.
  services.gnome.gnome-keyring.enable = true;

  environment.systemPackages = with pkgs; [
    bubblewrap
    kdePackages.dolphin
    playerctl
  ];

  # RDNA 4 (RX 9070 XT) - use the current nixpkgs Mesa/RADV stack.
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      vulkan-loader
      vulkan-tools
    ];
    extraPackages32 = with pkgs.pkgsi686Linux; [
      vulkan-loader
    ];
  };

  # Enable Docker
  virtualisation.docker = {
    enable = true;
  };

  # Enable Steam
  programs.steam = {
    enable = true;
    gamescopeSession.enable = true;
    extraCompatPackages = with pkgs; [
      proton-ge-bin
    ];
  };

  programs.gamescope = {
    enable = true;
    capSysNice = false;
  };
}
