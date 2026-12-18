usage() {
  cat <<'EOF'
Usage: agent-workstation <command>

  prepare                 Set up storage and the dedicated host Ethernet link
  create [APPLE_IPSW]      Create the golden image from Apple's restore image
  boot-golden [SETUP_DMG]  Open the golden image for credential-free provisioning
  clone                   Create the persistent VM from the stopped golden image
  run [--headless]        Start the persistent VM
  stop                    Stop the persistent VM
  list                    Show the images in workstation storage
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
  run) [[ $# -eq 1 || ($# -eq 2 && $2 == --headless) ]] || fail "usage: agent-workstation run [--headless]" ;;
  prepare|clone|stop|list) [[ $# -eq 1 ]] || fail "unexpected arguments for $command" ;;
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

require_new_image() {
  local image="$TART_HOME/vms/$1"
  [[ ! -e $image && ! -L $image ]] || fail "image $1 already exists"
}

prepare_bridge() {
  local default_interface ipv6_route service link
  default_interface=$(/sbin/route -n get default | awk '/interface:/{print $2}') ||
    fail "could not verify the host's default route"
  [[ -n $default_interface && $default_interface != "$WORKSTATION_BRIDGE" ]] ||
    fail "the bridge cannot carry the host's default route"
  if ipv6_route=$(/sbin/route -n get -inet6 default 2>/dev/null); then
    [[ $(awk '/interface:/{print $2}' <<< "$ipv6_route") != "$WORKSTATION_BRIDGE" ]] ||
      fail "the bridge cannot carry the host's IPv6 default route"
  fi

  service=$(/usr/sbin/networksetup -listnetworkserviceorder | awk -v device="$WORKSTATION_BRIDGE" '
    /^\([0-9]+\) / {name = $0; sub(/^\([0-9]+\) /, "", name)}
    /^\(\*\) / {name = ""}
    index($0, ", Device: " device ")") {print name; exit}
  ')
  [[ -n $service ]] || fail "no enabled macOS network service found for $WORKSTATION_BRIDGE"

  sudo /usr/sbin/networksetup -setv4off "$service"
  sudo /usr/sbin/networksetup -setv6off "$service"
  sudo /sbin/ifconfig "$WORKSTATION_BRIDGE" up
  for _ in {1..10}; do
    link=$(/sbin/ifconfig "$WORKSTATION_BRIDGE")
    [[ $link != *'status: active'* ]] || return 0
    sleep 1
  done
}

set_golden_resources() {
  tart set "$golden" --cpu "$WORKSTATION_CPU" --memory "$WORKSTATION_MEMORY_MIB"
}

case "$command" in
  create|clone|boot-golden)
    exec 9>>"$TART_HOME/.golden.lock"
    /usr/bin/lockf -t 0 9 || fail "another golden image operation is in progress"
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
  list) exec tart list ;;
esac

bridge_info=$(/sbin/ifconfig "$WORKSTATION_BRIDGE") || fail "bridge $WORKSTATION_BRIDGE is unavailable"
[[ $bridge_info == *'status: active'* ]] ||
  fail "bridge $WORKSTATION_BRIDGE has no active link. Check the cable and run: agent-workstation prepare"
if [[ $bridge_info == *$'\tinet '* || $bridge_info == *$'\tinet6 '* ]]; then
  fail "remove the host's IPv4 and IPv6 addresses from $WORKSTATION_BRIDGE before starting the VM"
fi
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

if [[ $# -eq 2 ]]; then
  run_options+=(--no-graphics)
fi
exec tart run "${run_options[@]}" "$workstation"
