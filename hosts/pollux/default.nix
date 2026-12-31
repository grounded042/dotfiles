{ config, lib, pkgs, username, rex, rex-rune, ... }:

let
  # Blender 5.1.1 ships RDNA 4 (gfx1201) Cycles HIP and HIP-RT kernels, but
  # NixOS links Blender against LLVM 19 while ROCm's libamd_comgr uses LLVM 22.
  # Preloading libamd_comgr avoids LLVM symbol collision segfaults during GPU init.
  blenderHip = pkgs.symlinkJoin {
    name = "blender-hip-${pkgs.blender.version}";
    paths = [ (pkgs.blender.override { rocmSupport = true; }) ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/blender \
        --prefix LD_PRELOAD : "${pkgs.rocmPackages.rocm-comgr}/lib/libamd_comgr.so"
    '';
  };
in
{
  imports = [
    ./hardware-configuration.nix
  ];

  home-manager.sharedModules = [
    rex.homeManagerModules.default
    {
      programs.rex.enable = true;
      services.rex = {
        enable = true;
        tailscale = {
          enable = true;
          hostname = "rex-pollux";
        };
      };
    }
  ];

  # Keep user services (such as the personal Rex server) running at boot and across logouts.
  users.users.${username}.linger = true;

  # Preserve Rex's binary directory at the front of PATH in interactive shells.
  environment.interactiveShellInit = ''
    if [ -n "$REX_BIN_DIR" ]; then
      export PATH="$REX_BIN_DIR:$PATH"
    fi
  '';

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
    benchup
    blenderHip
    bubblewrap
    kdePackages.dolphin
    playerctl
    rex-rune.packages.${pkgs.stdenv.hostPlatform.system}.default
    rocmPackages.rocminfo
  ];

  # Rex Rune binary cache
  nix.settings = {
    extra-substituters = [ "https://rex-rune.cachix.org" ];
    extra-trusted-public-keys = [ "rex-rune.cachix.org-1:a4YAUumUdnqntmKL5x1x7tg5v6JQ7Th2S8oBIZlO71E=" ];
  };

  # RDNA 4 (RX 9070 XT) - use the current nixpkgs Mesa/RADV stack + ROCm runtime.
  hardware.amdgpu.opencl.enable = true;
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
