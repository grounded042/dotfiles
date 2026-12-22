#!/bin/bash
set -euo pipefail

fail() {
  printf 'configure-agent: %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<'EOF'
Run this as agent in the persistent VM.

  bash configure-agent.sh network AGENT_GATEWAY_IPV4 MINI_LAN_IPV4 [MINI_LAN_IPV6]
  bash configure-agent.sh github 'Display Name' verified-email@example.com
  bash configure-agent.sh verify-git [git@github.com:OWNER/REPO.git]
  bash configure-agent.sh codex
  bash configure-agent.sh docker [DOCKER_HOST]
EOF
}

[[ $(id -un) == agent ]] || fail "run this as agent in the persistent VM"
umask 077

assert_blocked() {
  if /usr/bin/nc -G 3 -z "$1" "$2"; then
    fail "a direct connection succeeded to $1 on port $2"
  fi
  printf 'No direct connection to %s on port %s\n' "$1" "$2"
}

generate_key() {
  local key=$1 email=$2
  if [[ -s $key && -s $key.pub ]]; then
    return
  fi
  [[ ! -e $key && ! -L $key && ! -e $key.pub && ! -L $key.pub ]] ||
    fail "incomplete key pair at $key. Restore its missing half before retrying"
  ssh-keygen -q -t ed25519 -N '' -C "$email" -f "$key"
}

command=${1:-help}
case "$command" in
  network)
    [[ $# -eq 3 || $# -eq 4 ]] || fail "specify the Agent gateway and Mini LAN address"
    [[ $2 != -* && $3 != -* && ${4:-} != -* ]] || fail "supply network addresses"
    route=$(/sbin/route -n get default)
    gateway=$(awk '/gateway:/{print $2}' <<< "$route")
    interface=$(awk '/interface:/{print $2}' <<< "$route")
    [[ $gateway == "$2" ]] || fail "guest gateway is $gateway, expected $2"
    address=$(/usr/sbin/ipconfig getifaddr "$interface") || fail "could not find a guest IPv4 address on $interface"
    printf 'Guest IPv4 address on %s is %s\n' "$interface" "$address"
    curl --fail --silent --show-error --max-time 10 --output /dev/null https://github.com/
    printf 'Outbound HTTPS works\n'
    assert_blocked "$3" 5900
    assert_blocked "$gateway" 443
    if /sbin/route -n get -inet6 default >/dev/null 2>&1; then
      [[ $# -eq 4 ]] || fail "guest has an IPv6 default route. Supply the Mini's trusted IPv6 address to test it"
      assert_blocked "$4" 5900
    fi
    ;;
  github)
    [[ $# -eq 3 && -n $2 && $3 == *@* && ! $3 =~ [[:space:],] ]] ||
      fail "specify the machine account's display name and verified email"
    git_dir="$HOME/.config/git"
    install -d -m 0700 "$HOME/.ssh" "$git_dir"
    exec 9>>"$git_dir/.workstation-key-setup.lock"
    /usr/bin/lockf -t 0 9 || fail "GitHub key setup is already running"
    generate_key "$HOME/.ssh/github-auth" "$3"
    generate_key "$HOME/.ssh/github-signing" "$3"
    git config --file "$git_dir/identity" --replace-all user.name "$2"
    git config --file "$git_dir/identity" --replace-all user.email "$3"
    signer="$3 $(cat "$HOME/.ssh/github-signing.pub")"
    touch "$git_dir/allowed_signers"
    if ! grep -Fxq "$signer" "$git_dir/allowed_signers"; then
      printf '%s\n' "$signer" >> "$git_dir/allowed_signers"
    fi
    printf '\nRegister this public key as a GitHub Authentication Key\n'
    cat "$HOME/.ssh/github-auth.pub"
    printf '\nRegister this public key as a GitHub Signing Key\n'
    cat "$HOME/.ssh/github-signing.pub"
    ;;
  verify-git)
    [[ $# -le 2 ]] || fail "specify at most one GitHub SSH remote"
    work_dir=$(mktemp -d "${TMPDIR:-/tmp}/workstation-signing.XXXXXXXX")
    trap 'rm -rf -- "$work_dir"' EXIT
    git -C "$work_dir" init -q
    git -C "$work_dir" commit --allow-empty -m 'Verify workstation SSH signing'
    git -C "$work_dir" verify-commit HEAD
    git -C "$work_dir" tag -m 'Verify workstation tag signing' workstation-test
    git -C "$work_dir" verify-tag workstation-test
    if [[ $# -eq 2 ]]; then
      [[ $2 == git@github.com:* || $2 == ssh://git@github.com/* ]] || fail "use a GitHub SSH remote"
      git ls-remote "$2" HEAD
    fi
    ;;
  codex)
    [[ $# -eq 1 ]] || fail "codex setup takes no arguments"
    if ! codex login status; then
      codex login
      codex login status
    fi
    ;;
  docker)
    [[ $# -le 2 ]] || fail "specify at most one Docker host name or IP address"
    docker_host=${2:-agent-docker.local}
    [[ -n $docker_host && $docker_host != -* && ! $docker_host =~ [[:space:]] ]] ||
      fail "invalid Docker host: $docker_host"
    command -v docker >/dev/null 2>&1 ||
      fail "docker CLI not found; rebuild the macOS guest profile first"

    ssh_dir="$HOME/.ssh"
    ssh_conf_dir="$ssh_dir/config.d"
    docker_key="$ssh_dir/docker-engine"
    docker_known_hosts="$ssh_dir/docker_known_hosts"
    install -d -m 0700 "$ssh_dir" "$ssh_conf_dir"
    exec 9>>"$ssh_dir/.docker-setup.lock"
    /usr/bin/lockf -t 0 9 || fail "Docker setup is already running"

    generate_key "$docker_key" "agent@agent-workstation-docker"
    cat > "$ssh_conf_dir/docker" <<EOF
Host agent-docker
  HostName $docker_host
  User docker
  IdentityFile ~/.ssh/docker-engine
  IdentitiesOnly yes
  ForwardAgent no
  StrictHostKeyChecking yes
  CheckHostIP no
  UserKnownHostsFile ~/.ssh/docker_known_hosts
  ServerAliveInterval 30
  ServerAliveCountMax 3
EOF
    chmod 0600 "$ssh_conf_dir/docker"
    touch "$docker_known_hosts"
    chmod 0600 "$docker_known_hosts"

    if docker context inspect agent-docker >/dev/null 2>&1; then
      docker context update agent-docker --docker 'host=ssh://agent-docker' >/dev/null
    else
      docker context create agent-docker --docker 'host=ssh://agent-docker' >/dev/null
    fi
    docker context use agent-docker >/dev/null

    printf '\nDedicated Docker SSH public key (%s.pub):\n' "$docker_key"
    cat "$docker_key.pub"

    if ! /usr/bin/nc -G 3 -z "$docker_host" 22 >/dev/null 2>&1; then
      printf '\n%s is not reachable on port 22 yet.\n' "$docker_host"
      printf 'On the Mac mini, create and start the Linux Docker VM with the public key above, then re-run this command.\n'
      exit 0
    fi

    if ! ssh-keygen -F "$docker_host" -f "$docker_known_hosts" >/dev/null 2>&1; then
      printf '\nCompare the SSH fingerprint below with the Linux VM Tart console before typing yes:\n'
      ssh -o StrictHostKeyChecking=ask -o BatchMode=no -o ConnectTimeout=5 agent-docker true
    fi

    docker version
    docker compose version
    docker buildx version
    ;;
  help|-h|--help) usage ;;
  *) usage >&2; fail "unknown command $command" ;;
esac
