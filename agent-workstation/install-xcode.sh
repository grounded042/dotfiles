#!/bin/bash
set -euo pipefail

if [[ $(id -un) != agent ]]; then
  printf 'Run this as the agent user in the macOS guest.\n' >&2
  exit 1
fi

setup_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
xcode=/Applications/Xcode.app
developer="$xcode/Contents/Developer"

if [[ ! -e $xcode && ! -L $xcode ]]; then
  work_dir=$(mktemp -d "$HOME/.agent-xcode.XXXXXXXX")
  trap 'rm -rf -- "$work_dir"' EXIT
  (
    cd "$work_dir"
    xip --expand "$setup_dir/Xcode.xip"
    sudo mv -n Xcode.app /Applications/
  )
fi

sudo xcode-select --switch "$developer"
sudo "$developer/usr/bin/xcodebuild" -runFirstLaunch
"$developer/usr/bin/xcodebuild" -downloadPlatform iOS
sw_vers
"$developer/usr/bin/xcodebuild" -version
xcrun simctl list runtimes

if [[ -d $xcode/Contents/Applications/DeviceHub.app ]]; then
  open "$xcode/Contents/Applications/DeviceHub.app"
else
  open "$developer/Applications/Simulator.app"
fi
