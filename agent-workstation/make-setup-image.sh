#!/bin/bash
set -euo pipefail

if [[ $# -ne 2 || $1 != /*.xip || ! -f $1 || $2 != /*.dmg || $2 == *:* ]]; then
  printf 'Usage: bash make-setup-image.sh /absolute/path/to/Xcode.xip /absolute/path/to/agent-setup.dmg\n' >&2
  exit 2
fi

archive=$1
output=$2
if [[ -e $output || -L $output ]]; then
  printf 'Setup image already exists at %s\n' "$output" >&2
  exit 1
fi

source_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
repo_dir=$(cd "$source_dir/.." && pwd -P)
work_dir=$(mktemp -d "$(dirname "$output")/.agent-setup.XXXXXXXX")
trap 'rm -rf -- "$work_dir"' EXIT
payload="$work_dir/payload"
profile="$payload/profile"
mkdir -p "$profile"/{agent-workstation,hosts/agent-workstation,modules/git,modules/rex,packages/codex}

cp "$source_dir"/{bootstrap-guest.sh,install-xcode.sh,configure-agent.sh} "$payload/"
cp "$source_dir"/{flake.nix,flake.lock} "$profile/agent-workstation/"
cp "$repo_dir"/hosts/agent-workstation/{default.nix,system.nix,agent-context.md} "$profile/hosts/agent-workstation/"
cp "$repo_dir"/modules/{development.nix,ghostty.nix,tmux.nix,zsh.nix} "$profile/modules/"
cp "$repo_dir/modules/git/shared.nix" "$profile/modules/git/"
cp -R "$repo_dir"/modules/{ghostty-shader,neovim} "$profile/modules/"
cp "$repo_dir"/modules/rex/{default.nix,init.lua,theme} "$profile/modules/rex/"
cp "$repo_dir/packages/codex/default.nix" "$profile/packages/codex/"
cp -c "$archive" "$payload/Xcode.xip"
hdiutil makehybrid -hfs -hfs-volume-name AGENT_SETUP -o "$work_dir/setup.dmg" "$payload"
ln "$work_dir/setup.dmg" "$output"
printf 'Setup image ready at %s\n' "$output"
