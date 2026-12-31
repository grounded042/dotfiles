# macOS agent workstation

Run as `agent` in the persistent ARM64 Tart VM on the Mac mini. The current guest runs macOS 27.3 with Xcode 27.3, the iOS Simulator, and Blender 5.1.1. Keep project files and credentials inside the VM.

Screens 5, Apple Screen Sharing, SSH, and any Rex session connect to the Mac mini. Use the Tart window and the guest's Terminal to work inside the VM. The guest uses the Agent VLAN for outbound internet.

## Apply the profile in an existing VM

In Terminal inside the persistent VM, clone the published dotfiles and run the initial switch. The bootstrap installs Nix and Homebrew if needed and runs `darwin-rebuild` from the pinned root flake.

```sh
git clone https://github.com/OWNER/dotfiles.git "$HOME/dotfiles"
cd "$HOME/dotfiles"
bash agent-workstation/bootstrap-guest.sh
```

For Determinate Nix, put `{ nix.enable = false; }` in `agent-workstation/local.nix` before the first switch and keep using the bootstrap script for subsequent switches so it reads that override.

On subsequent updates, pull and switch from the checkout. The guest configuration under `hosts/agent-workstation/` imports the same development module as the other machines. It reads Git author information and SSH keys from the guest account. The switch works in a running VM.

```sh
git pull --ff-only
sudo darwin-rebuild switch --flake .#agent-workstation --no-update-lock-file
```

## Host and network setup

1. Put the dedicated Ethernet port on an access port for the Agent VLAN. Run `networksetup -listnetworkserviceorder` to map its macOS network service to its `en` device.
2. Allow Agent VLAN DHCP, DNS, and internet access. Block guest-initiated connections to trusted networks, addresses on the Mac mini's other interfaces, and gateway management. Block incoming connections from other networks. Apply those rules to both address families, or disable IPv6 routing for that VLAN.
3. Add this block under `configuration` in `current_system.nix` and substitute the actual APFS volume and device. Run `darwin-rebuild-mini switch --no-gc`.

   ```nix
   programs.agentWorkstation = {
     enable = true;
     volumeMount = "/Volumes/AgentStorage";
     bridgeInterface = "en5";
     cpuCount = 6;
     memoryMiB = 8192;
   };
   ```

4. Run `agent-workstation prepare` on the Mini. It prepares the workstation storage directory, disables host IPv4 and IPv6 on the selected Ethernet service, and brings up the link. It checks that the selected device does not carry the host's default route. The module also adds a narrow `sudo` rule for `/sbin/ifconfig <bridgeInterface> up` so `run` and `docker-run` automatically bring the link back up if macOS downs it after a VM shutdown.

Start Tart as your regular Mac mini user after login, with its login keychain unlocked. The launcher requires the configured volume and an active bridge with no host IP addresses for VM boots. [Tart host login requirements](https://tart.run/faq/#headless-machines)

## Set up remote access

Set this up on the Mac mini once it has joined your tailnet. You can use both tools during guest provisioning and day-to-day operation.

### Screens 5 for the guest desktop

1. On the Mac mini, open **System Settings → General → Sharing → Screen Sharing**. Enable it for your host account and restrict access to your trusted devices in the tailnet policy.
2. Connect your client to Tailscale. Add a custom connection in Screens 5 using the Mini's regular Tailscale hostname or the address from `tailscale ip -4` on the Mini. Share the host desktop session that runs Tart.
3. Open the Tart window from that desktop. Open Terminal inside the window for a guest shell. Keep guest Screen Sharing and Remote Login disabled.

[Apple Screen Sharing](https://support.apple.com/guide/mac-help/mh11848/mac) · [Screens 5 over Tailscale](https://help.edovia.com/en/screens-5/connecting-anywhere/tailscale)

### Rex for the Mac mini terminal

1. Open Rex on the Mac mini while logged in as the host user. In **Settings → Server → Tailscale**, turn on **Serve over Tailscale** and sign in to your tailnet. Keep **Limit access to your Tailscale account** enabled for personal access. Rex will have its own tailnet hostname.
2. On the Mini, go to **Settings → Server → Pair from Another Device** and copy the **Remote Address** once it is ready. On your client, choose **Add Remote Host…** in Rex and paste that address. Use the QR code in the Mini's Rex settings to pair a mobile Rex client.
3. Open a terminal on that Rex host and run `agent-workstation list` to verify you can manage the VM. You can start a stopped VM headlessly from this terminal with `agent-workstation run --headless`. Use Screens 5 and the Tart window to interact with the guest desktop.

Home Manager installs the Rex keybindings, custom action, and theme on both the Mini and the guest. Run `rex config reload` locally on the machine running Rex Server. On a Mac with the dotfiles installed, open a local Rex session, press **⌘⇧P**, and run **Apply Dotfiles Settings** to apply the theme, typography, and copy-on-selection preference to that client. The theme import reads the theme file from the client Mac.

[Rex Server settings](https://www.superlogical.com/rex/docs/reference/mac-settings) · [Rex remote access](https://www.superlogical.com/rex/docs/linux/remote-access)

## Build the golden image

On the host, run `agent-workstation create` to install the latest macOS restore image Apple offers for the host on a 256 GB virtual disk. For a repeatable rebuild, pass the saved Apple IPSW path as `agent-workstation create /absolute/path/to/Restore.ipsw`. The golden image and new clones use the `cpuCount` and `memoryMiB` settings from the host configuration. [Tart image creation](https://tart.run/quick-start/#creating-a-macos-vm-image-from-scratch)

Download the latest stable Xcode compatible with the guest from Apple on a trusted machine. From the dotfiles root on the host, package the signed XIP, the public-input bootstrap flake, and the guest's configuration files into a read-only provisioning image. The bootstrap flake loads the same host and development modules before the guest has GitHub access. Use the actual XIP path and an absolute output path on a volume with sufficient space. [Apple Developer downloads](https://developer.apple.com/download/all/) · [Xcode requirements](https://developer.apple.com/xcode/system-requirements/)

```sh
bash agent-workstation/make-setup-image.sh /absolute/path/to/Xcode.xip /absolute/path/to/agent-setup.dmg
agent-workstation boot-golden /absolute/path/to/agent-setup.dmg
```

Complete macOS Setup Assistant with a local administrator whose short name is `agent`. Skip Apple Account sign-in and keep SIP and Gatekeeper enabled. From Terminal inside the guest, run the golden bootstrap. It installs upstream multi-user Nix and Homebrew if needed, activates the shared profile, and installs Xcode. [Install Nix](https://nixos.org/download/#nix-install-macos) · [Install Homebrew](https://brew.sh/)

```sh
bash /Volumes/AGENT_SETUP/bootstrap-guest.sh --golden
```

The Xcode script installs the signed archive, runs first-launch setup, and downloads only the iOS Simulator runtime. Xcode 27 opens **Device Hub**. Select an iPhone in **Simulators** and click **Boot**. You can also open it from **Xcode → Open Developer Tool → Device Hub**. If the iOS runtime is missing, open **Xcode → Settings → Components** and install the iOS runtime there. [Device Hub](https://developer.apple.com/documentation/xcode/managing-your-simulated-and-physical-devices-in-device-hub/) · [Xcode components](https://developer.apple.com/documentation/xcode/downloading-and-installing-additional-xcode-components)

Record the printed versions and Apple IPSW identifier with the golden image. Check that Chrome opens and `sudo -n true` works as `agent`. Confirm the image contains no project checkouts, GitHub keys, Codex logins, Apple Developer identities, or project credentials. Shut down the guest. On the host, run `agent-workstation clone` once, then `agent-workstation run` to open the persistent workstation.

## Provision the persistent VM

Verify network isolation before adding credentials. From the persistent guest, run the network check with the Agent VLAN gateway IPv4 address and the Mini's trusted LAN IPv4 address. If IPv6 is routed to the guest, also pass the Mini's trusted LAN IPv6 address as the last argument.

```sh
bash "$HOME/agent-workstation/configure-agent.sh" network AGENT_GATEWAY_IPV4 MINI_LAN_IPV4
```

The check confirms the guest's gateway, outbound HTTPS, and blocked connections to the Mini's Screen Sharing port and gateway management. Use endpoints that respond from a trusted network. Verify the firewall also blocks other trusted services and inbound connections to the guest. Briefly disconnect the dedicated Ethernet uplink and confirm the Tart window remains usable through Screens 5 or Apple Screen Sharing on the host. If you applied the profile from a checkout, run `agent-workstation/configure-agent.sh` from that checkout for the network and account steps.

### GitHub

Create a dedicated GitHub machine account and invite it only to the needed repositories. Protect the default branch with a ruleset requiring signed commits and a human-approved pull request. Keep the machine account off the bypass list. [Collaborator permissions](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/repository-access-and-collaboration/permission-levels-for-a-personal-account-repository) · [GitHub rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets)

Run the GitHub setup inside the guest with the machine account's display name and verified or GitHub-provided noreply email. The script creates separate Ed25519 keys for authentication and signing with empty passphrases for unattended use. It reuses existing key pairs. Register the printed public keys under their indicated types on the machine account. [Add GitHub SSH keys](https://docs.github.com/en/authentication/connecting-to-github-with-ssh/adding-a-new-ssh-key-to-your-github-account)

```sh
bash "$HOME/agent-workstation/configure-agent.sh" github 'Machine Account' '12345+agent@users.noreply.github.com'
bash "$HOME/agent-workstation/configure-agent.sh" verify-git git@github.com:OWNER/REPO.git
```

`verify-git` creates and verifies a signed commit and tag in a temporary repo, then checks read access to the supplied remote. Check GitHub's host key fingerprint when SSH first prompts. To check write access and GitHub verification, push a signed test commit on a branch and confirm its **Verified** badge. [GitHub host keys](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints)

Use ordinary Git with the workstation's SSH commit signing. Land changes through human review.

### Codex

Run `bash "$HOME/agent-workstation/configure-agent.sh" codex` in the guest and complete ChatGPT sign-in if prompted. The guest configuration stores Codex credentials in `~/.codex/auth.json`, saves history, enables autonomous shell access, and disables automatic daemon startup. After switching from Keychain storage, run the sign-in step again if needed. Codex reads the VM's operating guidance from `~/.codex/AGENTS.md` at session start. Start a test session and check `codex resume` after restarting. [Codex configuration reference](https://developers.openai.com/codex/config-reference) · [Global Codex guidance](https://learn.chatgpt.com/docs/agent-configuration/agents-md)

### Apple signing

1. Keep the App Store Connect API key at the **Developer** role. Store its configuration in `~/.config/appstoreconnect/config.env` inside the guest, with `ASC_KEY_PATH`, `ASC_KEY_ID`, and `ASC_ISSUER_ID`. Keep the API private key in the guest and leave iCloud signed out. [Apple Developer roles](https://developer.apple.com/help/account/access/roles)
2. Generate the signing private key and certificate signing request (CSR) inside the guest. Have an **Account Holder** or **Admin** issue the Apple Distribution certificate from that CSR. Install the certificate in the dedicated signing keychain for headless signing. Keep the signing private key inside the guest.
3. Install an App Store Connect provisioning profile for each app that matches its bundle ID and the VM's Apple Distribution certificate.

### TestFlight Internal Only

1. Archive the app with native `xcodebuild` using manual distribution signing, the VM's Apple Distribution certificate, and the matching provisioning profile.
2. Export and upload with `xcodebuild -exportArchive`. Set `signingStyle=manual`, `method=app-store-connect`, `destination=upload`, and `testFlightInternalTestingOnly=true` in `ExportOptions.plist`. Set `signingCertificate` to `Apple Distribution` and map bundle IDs to their profiles with `provisioningProfiles`.
3. Source `~/.config/appstoreconnect/config.env` inside the guest. Authenticate the upload with the Developer API key using `-allowProvisioningUpdates`, `-authenticationKeyPath "$ASC_KEY_PATH"`, `-authenticationKeyID "$ASC_KEY_ID"`, and `-authenticationKeyIssuerID "$ASC_ISSUER_ID"`.
4. After processing, verify the build is marked `INTERNAL_ONLY` in App Store Connect. Obtain separate authorization for a public release. [TestFlight Internal Only](https://developer.apple.com/documentation/Xcode/distributing-your-app-for-beta-testing-and-releases)

## Docker Engine peer VM

Nested virtualization is unavailable inside macOS Tart guests, so Docker Engine runs in a persistent ARM64 NixOS Tart VM (`agent-workstation-docker`, default 4 vCPUs, 8 GiB RAM, 80 GB virtual disk) bridged to the same Agent VLAN. Docker listens only on its Linux Unix socket, defaults published container ports to Linux `127.0.0.1`, drops non-loopback container ingress, and accepts key-only SSH as `docker` with no host shares or credentials.

The `agent-docker` context connects over SSH to the current peer running Docker Engine 29.6.1.

### Provision Docker (without interrupting the macOS VM)

1. On the Mac mini, apply the updated host profile (`darwin-rebuild-mini switch --no-gc`). Do not run `agent-workstation prepare` while the macOS VM is running.
2. In the running macOS VM, update the guest profile and generate the dedicated Docker SSH key and context:

   ```sh
   cd "$HOME/dotfiles"
   git pull --ff-only
   sudo darwin-rebuild switch --flake .#agent-workstation --no-update-lock-file
   bash agent-workstation/configure-agent.sh docker
   ```

   Copy the printed `ssh-ed25519 ...` public key. (If mDNS `.local` resolution is unavailable on the bridge, pass the Linux VM's Agent VLAN IP as an argument instead of the default `agent-docker.local`.)
3. On the Mac mini, build and create the NixOS VM in one command, then boot it:

   ```sh
   agent-workstation docker-create 'ssh-ed25519 AAAA... agent@agent-workstation-docker'
   agent-workstation docker-run
   ```

   `docker-create` builds the pure `nixosConfigurations.agent-workstation-docker` EFI image (via the Mini's Linux builder), creates an 80 GB Tart VM without overwriting an existing VM, and writes the public key to a read-only ISO attached to the Linux VM. On boot, the Tart console prints the Linux VM's ED25519 SSH host key fingerprint.
4. Back in the macOS VM, run `bash agent-workstation/configure-agent.sh docker` again. Compare the SSH host key fingerprint prompt against the Linux Tart console before typing `yes`. The script pins the key in `~/.ssh/docker_known_hosts`, selects the `agent-docker` Docker context, and checks `docker version`, `docker compose version`, and `docker buildx version`.

### Day-to-day Docker operation

- Start or stop the Linux engine independently of the macOS VM from the Mac mini:

  ```sh
  agent-workstation docker-run --headless
  agent-workstation docker-stop
  ```

  Images and named volumes persist on the Linux VM's virtual disk across stops.
- Forward loopback container ports from Linux to macOS over SSH when running local services or tests:

  ```sh
  ssh -N -L 127.0.0.1:PORT:127.0.0.1:PORT agent-docker
  ```

  Repeat `-L` for each needed port (for example, database and object-storage ports during integration tests). Close the SSH forward when finished. `docker build` sends macOS checkout files to the Linux engine automatically. Runtime bind mounts resolve on the Linux VM.
- Verify isolation after provisioning: confirm `ss -tlnp` on Linux shows no Docker TCP API port, direct connections from another machine to published container ports fail, and connections from the Linux VM or a container to trusted LAN or gateway management addresses fail.

### Context recovery, key rotation, and Linux VM rebuilds

- **Recreate the Docker context:** Run `bash agent-workstation/configure-agent.sh docker [DOCKER_HOST]` in the macOS VM. It reuses the existing key pair and refreshes `~/.ssh/config.d/docker` and the `agent-docker` context.
- **Rotate the dedicated SSH key:** In the macOS VM, remove `~/.ssh/docker-engine` and `~/.ssh/docker-engine.pub`, then run `bash agent-workstation/configure-agent.sh docker` to generate a new pair. On the Mac mini, install the new public key and restart the Linux VM (retaining Docker volumes):

  ```sh
  agent-workstation docker-set-key 'ssh-ed25519 AAAA... agent@agent-workstation-docker'
  agent-workstation docker-stop
  agent-workstation docker-run --headless
  ```

- **Re-establish host-key trust after rebuilding the Linux VM:** After deliberately removing and recreating `agent-workstation-docker`, remove `~/.ssh/docker_known_hosts` in the macOS VM and re-run `bash agent-workstation/configure-agent.sh docker` to verify the new console fingerprint.

## Operate and recover

- For automatic login on guest boot, open **System Settings → Users & Groups** in the persistent VM, choose `agent` under **Automatically log in as**, and enter its password. This also starts the guest user session during a headless boot. Guest FileVault disables the option. [Apple automatic login](https://support.apple.com/en-ie/102316)
- When connected to the Mac mini's desktop, run `agent-workstation run` to open Tart. From a host SSH session after login, use `agent-workstation run --headless` for a headless boot. To switch to the graphical console, stop the headless VM with `agent-workstation stop` and start it from the host desktop.
- Keep `agent-workstation-golden` stopped and free of project credentials. If the persistent VM is compromised, shut it down and revoke its GitHub keys, Apple credentials, and Codex session. Preserve or remove the old VM deliberately before cloning again. The launcher refuses to replace an existing VM. Verify the replacement starts without provisioned credentials, then issue fresh keys and sign in again.
