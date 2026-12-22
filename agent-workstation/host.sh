usage() {
  cat <<'EOF'
Usage: agent-workstation <command>

  prepare                         Set up storage and the dedicated host Ethernet link
  create [APPLE_IPSW]             Create the golden image from Apple's restore image
  boot-golden [SETUP_DMG]         Open the golden image for credential-free provisioning
  clone                           Create the persistent VM from the stopped golden image
  run [--headless]                Start the persistent VM
  stop                            Stop the persistent VM
  docker-create PUBKEY [RAW_IMG]  Create the persistent Linux Docker VM
  docker-set-key PUBKEY           Replace the Linux Docker VM's authorized SSH public key
  docker-run [--headless]         Start the persistent Linux Docker VM
  docker-stop                     Stop the persistent Linux Docker VM
  list                            Show the images in workstation storage
EOF
}

fail() {
  printf 'agent-workstation: %s\n' "$*" >&2
  exit 1
}

command=${1:-help}
case "$command" in
  help|-h|--help) usage; exit 0 ;;
  create|boot-golden) [[ $# -le 2 ]] || fail "expected at most one path" ;;
  run|docker-run) [[ $# -eq 1 || ($# -eq 2 && $2 == --headless) ]] || fail "usage: agent-workstation $command [--headless]" ;;
  docker-create) [[ $# -eq 2 || $# -eq 3 ]] || fail "usage: agent-workstation docker-create PUBKEY [RAW_IMG]" ;;
  docker-set-key) [[ $# -eq 2 ]] || fail "usage: agent-workstation docker-set-key PUBKEY" ;;
  prepare|clone|stop|docker-stop|list) [[ $# -eq 1 ]] || fail "unexpected arguments for $command" ;;
  *) usage >&2; fail "unknown command $command" ;;
esac

[[ $EUID -ne 0 ]] || fail "run as the Mac mini's logged-in user to use its login keychain"

mount_point=$(/usr/sbin/diskutil info -plist "$WORKSTATION_VOLUME" |
  /usr/bin/plutil -extract MountPoint raw -o - - 2>/dev/null) ||
  fail "mount $WORKSTATION_VOLUME before using workstation storage"
[[ $mount_point == "$WORKSTATION_VOLUME" ]] || fail "$WORKSTATION_VOLUME is not mounted"

umask 077
export TART_HOME="$WORKSTATION_VOLUME/agent-workstation-tart"
[[ ! -L $TART_HOME ]] || fail "$TART_HOME must be a directory on the configured volume"
if [[ $command == prepare && ! -d $TART_HOME && ! -w $WORKSTATION_VOLUME ]]; then
  sudo /usr/bin/install -d -m 0700 -o "$(/usr/bin/id -un)" "$TART_HOME"
fi
mkdir -p "$TART_HOME"
[[ -O $TART_HOME ]] || fail "$TART_HOME must belong to the current user"

golden=agent-workstation-golden
workstation=agent-workstation
docker_vm=agent-workstation-docker
docker_key_iso="$TART_HOME/agent-docker-key.iso"

require_new_image() {
  local image="$TART_HOME/vms/$1"
  [[ ! -e $image && ! -L $image ]] || fail "image $1 already exists"
}

check_bridge_not_default() {
  local default_interface ipv6_route
  default_interface=$(/sbin/route -n get default | awk '/interface:/{print $2}') ||
    fail "could not verify the host's default route"
  [[ -n $default_interface && $default_interface != "$WORKSTATION_BRIDGE" ]] ||
    fail "the bridge cannot carry the host's default route"
  if ipv6_route=$(/sbin/route -n get -inet6 default 2>/dev/null); then
    [[ $(awk '/interface:/{print $2}' <<< "$ipv6_route") != "$WORKSTATION_BRIDGE" ]] ||
      fail "the bridge cannot carry the host's IPv6 default route"
  fi
}

check_bridge_no_host_ips() {
  local bridge_info=$1
  if [[ $bridge_info == *$'\tinet '* || $bridge_info == *$'\tinet6 '* ]]; then
    fail "remove the host's IPv4 and IPv6 addresses from $WORKSTATION_BRIDGE before starting the VM"
  fi
}

wait_for_bridge_active() {
  local link
  for _ in {1..10}; do
    link=$(/sbin/ifconfig "$WORKSTATION_BRIDGE")
    [[ $link != *'status: active'* ]] || return 0
    sleep 1
  done
  return 1
}

prepare_bridge() {
  local service
  check_bridge_not_default

  service=$(/usr/sbin/networksetup -listnetworkserviceorder | awk -v device="$WORKSTATION_BRIDGE" '
    /^\([0-9]+\) / {name = $0; sub(/^\([0-9]+\) /, "", name)}
    /^\(\*\) / {name = ""}
    index($0, ", Device: " device ")") {print name; exit}
  ')
  [[ -n $service ]] || fail "no enabled macOS network service found for $WORKSTATION_BRIDGE"

  sudo /usr/sbin/networksetup -setv4off "$service"
  sudo /usr/sbin/networksetup -setv6off "$service"
  sudo /sbin/ifconfig "$WORKSTATION_BRIDGE" up
  wait_for_bridge_active || true
}

ensure_bridge_ready() {
  local bridge_info
  bridge_info=$(/sbin/ifconfig "$WORKSTATION_BRIDGE") || fail "bridge $WORKSTATION_BRIDGE is unavailable"
  check_bridge_no_host_ips "$bridge_info"
  if [[ $bridge_info != *'status: active'* ]]; then
    check_bridge_not_default
    if ! /usr/bin/sudo -n /sbin/ifconfig "$WORKSTATION_BRIDGE" up 2>/dev/null; then
      fail "bridge $WORKSTATION_BRIDGE is down; run darwin-rebuild-mini switch (for passwordless link-up) or: sudo /sbin/ifconfig $WORKSTATION_BRIDGE up"
    fi
    wait_for_bridge_active ||
      fail "bridge $WORKSTATION_BRIDGE has no active link. Check the cable and run: agent-workstation prepare"
    bridge_info=$(/sbin/ifconfig "$WORKSTATION_BRIDGE") || fail "bridge $WORKSTATION_BRIDGE is unavailable"
    check_bridge_no_host_ips "$bridge_info"
  fi
}

set_golden_resources() {
  tart set "$golden" --cpu "$WORKSTATION_CPU" --memory "$WORKSTATION_MEMORY_MIB"
}

read_ed25519_pubkey() {
  local input=$1 key
  if [[ -f $input ]]; then
    key=$(<"$input")
  else
    key=$input
  fi
  key=${key%$'\r'}
  if [[ $key == *$'\n'* ]]; then
    fail "provide a single ssh-ed25519 public key line"
  fi
  if [[ ! $key =~ ^ssh-ed25519[[:space:]]+[A-Za-z0-9+/]+=*([[:space:]][^[:cntrl:]]*)?$ ]]; then
    fail "expected an ssh-ed25519 public key (string or .pub file path)"
  fi
  printf '%s\n' "$key"
}

write_docker_key_image() {
  local key=$1 work_dir stage_dir tmp_iso
  [[ ! -L $docker_key_iso ]] || fail "$docker_key_iso must not be a symlink"
  work_dir=$(mktemp -d "$TART_HOME/.docker-key.XXXXXXXX")
  stage_dir="$work_dir/payload"
  tmp_iso="$work_dir/agent-docker-key.iso"
  mkdir -p "$stage_dir"
  printf '%s\n' "$key" > "$stage_dir/authorized_keys"
  /usr/bin/hdiutil makehybrid -iso -joliet \
    -iso-volume-name AGENT_DOCKER_KEY \
    -joliet-volume-name AGENT_DOCKER_KEY \
    -o "$tmp_iso" "$stage_dir" >/dev/null || {
    rm -rf -- "$work_dir"
    fail "failed to create read-only SSH key image"
  }
  chmod 0600 "$tmp_iso"
  mv -f "$tmp_iso" "$docker_key_iso"
  rm -rf -- "$work_dir"
}

build_docker_raw_image() {
  local nix_bin image_dir raw_path
  local -a build_args
  nix_bin=$(command -v nix || printf '/nix/var/nix/profiles/default/bin/nix')
  [[ -x $nix_bin ]] || fail "nix binary not found; pass a prebuilt .raw image path"
  [[ -f "$WORKSTATION_DOTFILES/flake.nix" ]] ||
    fail "dotfiles flake not found at $WORKSTATION_DOTFILES; pass a prebuilt .raw image path"

  build_args=(
    --extra-experimental-features 'nix-command flakes'
    build --no-link --print-out-paths --no-update-lock-file
  )
  if [[ -n ${WORKSTATION_LINUX_BUILDER:-} ]]; then
    local user git_ssh_cmd
    user=$(/usr/bin/id -un)
    git_ssh_cmd="/usr/bin/sudo -n -H -u $user -- /usr/bin/ssh"
    build_args+=(--option builders "$WORKSTATION_LINUX_BUILDER")
    build_args+=("$WORKSTATION_DOTFILES#nixosConfigurations.agent-workstation-docker.config.system.build.image")
    image_dir=$(/usr/bin/sudo /usr/bin/env "GIT_SSH_COMMAND=$git_ssh_cmd" "$nix_bin" "${build_args[@]}") ||
      fail "failed to build NixOS Docker VM image"
  else
    build_args+=("$WORKSTATION_DOTFILES#nixosConfigurations.agent-workstation-docker.config.system.build.image")
    image_dir=$("$nix_bin" "${build_args[@]}") ||
      fail "failed to build NixOS Docker VM image"
  fi
  raw_path="$image_dir/agent-workstation-docker.raw"
  [[ -f $raw_path ]] || fail "expected raw image at $raw_path"
  printf '%s\n' "$raw_path"
}

case "$command" in
  create|clone|boot-golden)
    exec 9>>"$TART_HOME/.golden.lock"
    /usr/bin/lockf -t 0 9 || fail "another golden image operation is in progress"
    ;;
  docker-create|docker-set-key)
    exec 9>>"$TART_HOME/.docker.lock"
    /usr/bin/lockf -t 0 9 || fail "another Docker VM operation is in progress"
    ;;
esac

case "$command" in
  prepare) prepare_bridge ;;
  create)
    require_new_image "$golden"
    exec tart create "--from-ipsw=${2:-latest}" --disk-size 256 "$golden"
    ;;
  clone)
    require_new_image "$workstation"
    set_golden_resources
    exec tart clone "$golden" "$workstation"
    ;;
  stop) exec tart stop "$workstation" ;;
  docker-stop) exec tart stop "$docker_vm" ;;
  docker-set-key)
    pubkey=$(read_ed25519_pubkey "$2")
    write_docker_key_image "$pubkey"
    printf 'Updated %s. Restart the Linux Docker VM to apply the new key:\n  agent-workstation docker-stop && agent-workstation docker-run\n' "$docker_key_iso"
    exit 0
    ;;
  docker-create)
    require_new_image "$docker_vm"
    pubkey=$(read_ed25519_pubkey "$2")
    if [[ $# -eq 3 ]]; then
      [[ $3 == /* && $3 != *:* && -f $3 ]] || fail "use an absolute path to a raw NixOS disk image"
      raw_image=$3
    else
      raw_image=$(build_docker_raw_image)
    fi
    trap 'tart delete "$docker_vm" >/dev/null 2>&1 || true' EXIT
    tart create --linux "$docker_vm"
    rm -f "$TART_HOME/vms/$docker_vm/disk.img"
    cp "$raw_image" "$TART_HOME/vms/$docker_vm/disk.img"
    chmod 0600 "$TART_HOME/vms/$docker_vm/disk.img"
    tart set "$docker_vm" \
      --cpu "$WORKSTATION_DOCKER_CPU" \
      --memory "$WORKSTATION_DOCKER_MEMORY_MIB" \
      --disk-size "$WORKSTATION_DOCKER_DISK_GB"
    write_docker_key_image "$pubkey"
    trap - EXIT
    printf 'Created %s (%s vCPUs, %s MiB RAM, %s GB disk). Start it with:\n  agent-workstation docker-run\n' \
      "$docker_vm" "$WORKSTATION_DOCKER_CPU" "$WORKSTATION_DOCKER_MEMORY_MIB" "$WORKSTATION_DOCKER_DISK_GB"
    exit 0
    ;;
  list) exec tart list ;;
esac

ensure_bridge_ready
if [[ $command == prepare ]]; then
  printf 'Storage and %s are ready. Confirm the switch port is assigned to the Agent VLAN.\n' "$WORKSTATION_BRIDGE"
  exit 0
fi

run_options=(--net-bridged "$WORKSTATION_BRIDGE" --no-clipboard --no-audio)
if [[ $command == boot-golden ]]; then
  if [[ $# -eq 2 ]]; then
    [[ $2 == /*.dmg && $2 != *:* && -f $2 ]] || fail "use an absolute path to a staged .dmg file"
    run_options+=(--disk "$2:ro")
  fi
  set_golden_resources
  exec tart run "${run_options[@]}" "$golden"
fi

if [[ $command == docker-run ]]; then
  [[ -d "$TART_HOME/vms/$docker_vm" ]] || fail "Docker VM $docker_vm does not exist; run: agent-workstation docker-create PUBKEY"
  [[ -f $docker_key_iso && ! -L $docker_key_iso ]] || fail "missing key image at $docker_key_iso; run: agent-workstation docker-set-key PUBKEY"
  run_options+=(--disk "$docker_key_iso:ro")
  if [[ $# -eq 2 ]]; then
    run_options+=(--no-graphics)
  fi
  exec tart run "${run_options[@]}" "$docker_vm"
fi

if [[ $# -eq 2 ]]; then
  run_options+=(--no-graphics)
fi
exec tart run "${run_options[@]}" "$workstation"
