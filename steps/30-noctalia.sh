#!/usr/bin/env bash

# shellcheck source=../lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

if pkg_installed "$NOCTALIA_KEYRING_PKG"; then
  ok "Noctalia repo signing key installed"
else
  deb="$TMP_DIR/$NOCTALIA_KEYRING_PKG.deb"
  run curl -fsSL -o "$deb" "$NOCTALIA_KEYRING_URL"
  # It runs maintainer scripts as root, so make sure it's the keyring package before installing it.
  if ! is_dry_run && [[ "$(dpkg-deb -f "$deb" Package 2>/dev/null)" != "$NOCTALIA_KEYRING_PKG" ]]; then
    die "$NOCTALIA_KEYRING_URL didn't download the $NOCTALIA_KEYRING_PKG package; nothing was installed."
  fi
  sudo_run apt-get install -y "$deb"
fi

# Shipped in files/, not downloaded, so the server can't change which URIs or keyring apt trusts.
install_template "$FILES_DIR/apt/noctalia.sources" "$NOCTALIA_SOURCES_FILE" 0644 sudo "CODENAME=$UBUNTU_CODENAME"
apt_install "${PKGS_NOCTALIA[@]}"
