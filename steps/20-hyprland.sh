#!/usr/bin/env bash
# Step: Hyprland session (Ubuntu's 0.53 package) and the pieces a session needs, including
# hyprland-guiutils (Hyprland's own dialogs), rebuilt from Ubuntu 26.10's source package on 26.04.

# shellcheck source=../lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

apt_install "${PKGS_HYPRLAND[@]}"

GUIUTILS_DIR="$TMP_DIR/guiutils"
GUIUTILS_SRC="$GUIUTILS_DIR/src"

# Names of the installed packages, one per line, sorted (for comm).
installed_pkgs() { dpkg-query -W -f='${db:Status-Status} ${Package}\n' | awk '$1 == "installed" { print $2 }' | LC_ALL=C sort; }

# Download the pinned source package, verify it, unpack it into $GUIUTILS_SRC and give it the local
# version: a changelog entry, as dch would write it (without needing devscripts).
fetch_guiutils_source() {
  local f changelog
  mkdir -p "$GUIUTILS_DIR"
  for f in "${!GUIUTILS_SOURCES[@]}"; do
    run curl -fsSL -o "$GUIUTILS_DIR/$f" "$GUIUTILS_POOL_URL/$f"
    printf '%s  %s\n' "${GUIUTILS_SOURCES[$f]}" "$GUIUTILS_DIR/$f" | sha256sum -c --quiet \
      || die "$f doesn't match its pinned checksum; check GUIUTILS_* in lib/common.sh."
  done
  # --no-check: the archive's signature isn't checkable offline, and the checksums above cover it.
  run dpkg-source --no-check -x "$GUIUTILS_DIR/${GUIUTILS_PKG}_${GUIUTILS_SRC_VERSION}.dsc" "$GUIUTILS_SRC" >/dev/null
  changelog=$(<"$GUIUTILS_SRC/debian/changelog")
  printf '%s (%s) %s; urgency=medium\n\n  * Rebuilt for Ubuntu %s by dev-setup.\n\n -- dev-setup <dev-setup@localhost>  %s\n\n%s\n' \
    "$GUIUTILS_PKG" "$GUIUTILS_LOCAL_VERSION" "$UBUNTU_CODENAME" "$UBUNTU_VERSION_ID" "$(date -R)" "$changelog" \
    >"$GUIUTILS_SRC/debian/changelog"
}

if pkg_installed "$GUIUTILS_PKG"; then
  ok "already installed: $GUIUTILS_PKG"
elif pkg_has_candidate "$GUIUTILS_PKG"; then
  apt_install "$GUIUTILS_PKG"   # packaged by the release (26.10 on)
elif is_dry_run; then
  info "would build $GUIUTILS_PKG $GUIUTILS_LOCAL_VERSION from $GUIUTILS_POOL_URL and install it"
  CHANGED=$((CHANGED + 1))
else
  info "Building $GUIUTILS_PKG $GUIUTILS_LOCAL_VERSION (Ubuntu $UBUNTU_VERSION_ID doesn't package it)"
  apt_install build-essential curl   # dpkg-dev (in build-essential) unpacks and builds; both stay
  fetch_guiutils_source
  # The build dependencies (debhelper, the -dev packages) are only needed for the build: note what's
  # installed before them, so exactly the packages they add are removed again, built or not.
  before=$(installed_pkgs)
  sudo_run env DEBIAN_FRONTEND=noninteractive apt-get build-dep -y "$GUIUTILS_SRC"
  built=1
  (cd "$GUIUTILS_SRC" && run dpkg-buildpackage -b -us -uc -j"$(nproc)") || built=0
  mapfile -t added < <(LC_ALL=C comm -13 <(printf '%s\n' "$before") <(installed_pkgs))
  if ((${#added[@]})); then
    info "removing the build dependencies: ${added[*]}"
    sudo_run env DEBIAN_FRONTEND=noninteractive apt-get purge -y "${added[@]}"
  fi
  ((built)) || die "Building $GUIUTILS_PKG failed (see above). Hyprland works without it; it only warns at startup."
  # Only the tools: the build also makes hyprland-qtutils, an empty package for upgrades from it.
  sudo_run env DEBIAN_FRONTEND=noninteractive apt-get install -y \
    "$GUIUTILS_DIR/${GUIUTILS_PKG}_${GUIUTILS_LOCAL_VERSION}_$(dpkg --print-architecture).deb"
  notice "Hyprland: $GUIUTILS_PKG was built from source, since Ubuntu $UBUNTU_VERSION_ID doesn't package it. Its startup warning is gone from the next Hyprland start."
fi
