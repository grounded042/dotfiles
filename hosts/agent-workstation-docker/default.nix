{
  config,
  lib,
  modulesPath,
  pkgs,
  ...
}: let
  efiArch = config.nixpkgs.hostPlatform.efiArch;
  rootLabel = "nixos";
  keyDiskLabel = "AGENT_DOCKER_KEY";
  keyMountDir = "/run/agent-docker-key";
  authorizedKeyFile = "/run/agent-docker-ssh/docker.authorized_keys";
in {
  imports = [
    "${modulesPath}/profiles/minimal.nix"
    "${modulesPath}/profiles/qemu-guest.nix"
    "${modulesPath}/image/repart.nix"
  ];

  nixpkgs.hostPlatform = "aarch64-linux";
  system.stateVersion = "26.05";

  networking = {
    hostName = "agent-docker";
    useNetworkd = true;
    useDHCP = false;
    firewall = {
      enable = true;
      allowedTCPPorts = [22];
    };
  };

  systemd.network.networks."10-agent-vlan" = {
    matchConfig.Name = "en* eth*";
    networkConfig.DHCP = "yes";
  };

  # Advertise agent-docker.local over mDNS so macOS resolves it without DHCP reservations.
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
    publish = {
      enable = true;
      addresses = true;
    };
  };

  # Pure EFI/UKI image built with systemd-repart; grows to fill the Tart virtual disk on first boot.
  boot = {
    loader.grub.enable = false;
    growPartition = true;
    kernelParams = ["console=tty0"];
    supportedFilesystems = ["iso9660"];
  };

  fileSystems = {
    "/" = {
      device = "/dev/disk/by-label/${rootLabel}";
      fsType = "ext4";
      autoResize = true;
    };
    ${keyMountDir} = {
      device = "/dev/disk/by-label/${keyDiskLabel}";
      fsType = "iso9660";
      options = ["ro" "nofail" "x-systemd.device-timeout=5s"];
    };
  };

  image.repart = {
    name = "agent-workstation-docker";
    sectorSize = 512;
    partitions = {
      "10-esp" = {
        contents = {
          "/EFI/BOOT/BOOT${lib.toUpper efiArch}.EFI".source = "${pkgs.systemd}/lib/systemd/boot/efi/systemd-boot${efiArch}.efi";
          "/EFI/Linux/${config.system.boot.loader.ukiFile}".source = "${config.system.build.uki}/${config.system.boot.loader.ukiFile}";
        };
        repartConfig = {
          Type = "esp";
          Format = "vfat";
          SizeMinBytes = "128M";
        };
      };
      "20-root" = {
        storePaths = [config.system.build.toplevel];
        repartConfig = {
          Type = "root";
          Format = "ext4";
          Label = rootLabel;
          Minimize = "guess";
        };
      };
    };
  };

  users.mutableUsers = false;
  users.allowNoPasswordLogin = true;
  users.users.root.hashedPassword = "!";
  users.users.docker = {
    isNormalUser = true;
    hashedPassword = "!";
    extraGroups = ["docker"];
    shell = pkgs.bashInteractive;
  };

  # Stage the read-only host-provided public key with strict root ownership for sshd.
  systemd.services.agent-docker-key = {
    description = "Load authorized SSH public key from the read-only key volume";
    after = ["local-fs.target"];
    before = ["sshd.service"];
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      src=""
      if [ -s "${keyMountDir}/authorized_keys" ]; then
        src="${keyMountDir}/authorized_keys"
      elif [ -s "${keyMountDir}/AUTHORIZED_KEYS" ]; then
        src="${keyMountDir}/AUTHORIZED_KEYS"
      fi
      dst="${authorizedKeyFile}"
      ${pkgs.coreutils}/bin/mkdir -p "$(${pkgs.coreutils}/bin/dirname "$dst")"
      ${pkgs.coreutils}/bin/chmod 0755 "$(${pkgs.coreutils}/bin/dirname "$dst")"
      if [ -n "$src" ]; then
        ${pkgs.coreutils}/bin/install -m 0444 -o root -g root "$src" "$dst"
      else
        ${pkgs.coreutils}/bin/rm -f "$dst"
        echo "agent-docker-key: no authorized_keys found in ${keyMountDir}" >&2
      fi
    '';
  };

  services.openssh = {
    enable = true;
    openFirewall = false;
    hostKeys = [
      {
        path = "/etc/ssh/ssh_host_ed25519_key";
        type = "ed25519";
      }
    ];
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      AllowUsers = ["docker"];
      AllowTcpForwarding = "local";
      AllowAgentForwarding = false;
      X11Forwarding = false;
      AuthorizedKeysFile = authorizedKeyFile;
    };
  };

  # Print the SSH host key fingerprint to the Tart console so operators can verify it without logging in.
  systemd.services.agent-docker-console-info = {
    description = "Print SSH host key fingerprint to the VM console";
    after = ["sshd.service" "network-online.target"];
    wants = ["network-online.target"];
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      fp=$(${pkgs.openssh}/bin/ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub 2>/dev/null || echo "unavailable")
      ip4=$(${pkgs.iproute2}/bin/ip -4 -o addr show scope global 2>/dev/null | ${pkgs.gawk}/bin/awk '{print $4}' | ${pkgs.coreutils}/bin/paste -sd ', ' -)
      banner=$(cat <<EOF

      ============================================================
      agent-workstation-docker
      Hostname: ${config.networking.hostName}.local
      IPv4:     ''${ip4:-pending DHCP}
      SSH key:  $fp
      ============================================================

      EOF
      )
      printf '%s\n' "$banner" > /run/agent-docker-banner
      if [ -w /dev/tty1 ]; then
        printf '%s\n' "$banner" > /dev/tty1
      fi
      if [ -w /dev/console ]; then
        printf '%s\n' "$banner" > /dev/console
      fi
    '';
  };

  virtualisation.docker = {
    enable = true;
    enableOnBoot = true;
    listenOptions = ["/run/docker.sock"];
    daemon.settings = {
      # Default published container ports to Linux loopback rather than the VLAN interface.
      ip = "127.0.0.1";
    };
  };

  # Defense-in-depth: drop unsolicited inbound VLAN traffic to Docker containers even if a
  # Compose file explicitly binds 0.0.0.0. Loopback forwards over SSH and container egress stay open.
  systemd.services.agent-docker-ingress-guard = {
    description = "Block non-loopback ingress to Docker containers on external interfaces";
    after = ["docker.service"];
    requires = ["docker.service"];
    partOf = ["docker.service"];
    wantedBy = ["docker.service"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ipt="${pkgs.iptables}/bin/iptables"
      if "$ipt" -nL DOCKER-USER >/dev/null 2>&1; then
        "$ipt" -F DOCKER-USER
        "$ipt" -A DOCKER-USER -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN
        "$ipt" -A DOCKER-USER -i en+ -j DROP
        "$ipt" -A DOCKER-USER -i eth+ -j DROP
        "$ipt" -A DOCKER-USER -j RETURN
      fi
      ip6t="${pkgs.iptables}/bin/ip6tables"
      if "$ip6t" -nL DOCKER-USER >/dev/null 2>&1; then
        "$ip6t" -F DOCKER-USER
        "$ip6t" -A DOCKER-USER -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN
        "$ip6t" -A DOCKER-USER -i en+ -j DROP
        "$ip6t" -A DOCKER-USER -i eth+ -j DROP
        "$ip6t" -A DOCKER-USER -j RETURN
      fi
    '';
  };

  environment.systemPackages = with pkgs; [
    iproute2
  ];
}
