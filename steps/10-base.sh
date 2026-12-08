#!/usr/bin/env bash

# shellcheck source=../lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

apt_update
apt_install "${PKGS_BASE[@]}"

if [[ -e "$HOME/.local/bin/fd" ]]; then
  ok "fd link exists"
else
  run mkdir -p "$HOME/.local/bin"
  run ln -s /usr/bin/fdfind "$HOME/.local/bin/fd"
fi

# Nothing here adds Microsoft's main repo, whose .NET packages conflict with Ubuntu's, but the Intune
# app does.
install_file "$FILES_DIR/apt/dotnet-ubuntu-only.pref" /etc/apt/preferences.d/dotnet-ubuntu-only 0644 sudo
