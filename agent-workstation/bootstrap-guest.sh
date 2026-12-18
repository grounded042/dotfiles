#!/bin/bash
set -euo pipefail

if [[ $(id -un) != agent ]]; then
  printf 'Run this as the agent user in the macOS guest.\n' >&2
  exit 1
fi

if [[ $# -gt 1 || ($# -eq 1 && $1 != --golden) ]]; then
  printf 'Usage: bash bootstrap-guest.sh [--golden]\n' >&2
  exit 2
fi

setup_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
guest_flake=$(cd "$setup_dir/.." && pwd -P)
local_config="$setup_dir/local.nix"
nix=/nix/var/nix/profiles/default/bin/nix
brew=/opt/homebrew/bin/brew

if [[ $# -eq 1 ]]; then
  if [[ ! -f $setup_dir/Xcode.xip || ! -f $setup_dir/profile/agent-workstation/flake.nix ]]; then
    printf 'Attach the golden setup image containing the profile and Xcode.xip before running --golden.\n' >&2
    exit 1
  fi
  config_dir="$HOME/agent-workstation"
  mkdir -p "$config_dir"
  exec 9>>"$config_dir/.bootstrap.lock"
  /usr/bin/lockf -t 0 9 || { printf 'Golden provisioning is already running.\n' >&2; exit 1; }
  if [[ ! -e $config_dir/profile && ! -L $config_dir/profile ]]; then
    work_dir=$(mktemp -d "$config_dir/.profile.XXXXXXXX")
    trap 'rm -rf -- "$work_dir"' EXIT
    cp -R "$setup_dir/profile/." "$work_dir/"
    mv "$work_dir" "$config_dir/profile"
    trap - EXIT
  fi
  if [[ ! -e $config_dir/configure-agent.sh && ! -L $config_dir/configure-agent.sh ]]; then
    cp "$setup_dir/configure-agent.sh" "$config_dir/"
  fi
  guest_flake="path:$(cd "$config_dir/profile" && pwd -P)?dir=agent-workstation"
  local_config="$config_dir/local.nix"
elif [[ ! -f $guest_flake/flake.nix || ! -f $guest_flake/hosts/agent-workstation/default.nix ]]; then
  printf 'Run this script from the dotfiles checkout, or use --golden from the setup image.\n' >&2
  exit 1
fi

if [[ ! -x $nix ]]; then
  curl --proto '=https' --tlsv1.2 -fsSL https://nixos.org/nix/install | /bin/sh
fi

if [[ ! -x $brew ]]; then
  brew_installer=$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)
  /bin/bash -c "$brew_installer"
fi

flake_flags=(--no-update-lock-file)
if [[ -f $local_config ]]; then
  flake_flags+=(--impure)
else
  local_config=
fi

system_path=$(WORKSTATION_LOCAL_CONFIG="$local_config" \
  "$nix" --extra-experimental-features 'nix-command flakes' \
  build --no-link --print-out-paths "${flake_flags[@]}" \
  "$guest_flake#darwinConfigurations.agent-workstation.config.system.build.toplevel")
sudo -H /usr/bin/env "WORKSTATION_LOCAL_CONFIG=$local_config" \
  "$system_path/sw/bin/darwin-rebuild" \
  switch --flake "$guest_flake#agent-workstation" "${flake_flags[@]}"

if [[ $# -eq 1 ]]; then
  exec /bin/bash "$setup_dir/install-xcode.sh"
fi
