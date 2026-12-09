#!/usr/bin/env bash

# shellcheck source=../lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

apt_install "${PKGS_SHARE_PICKER[@]}"

# The build puts `git describe` in --version, as in "hyprland-preview-share-picker 0.3.1-r0-g07602ef [...]".
installed_version() { "$SHARE_PICKER_BIN" --version 2>/dev/null | awk '{ print $2 }'; }

if [[ "$(installed_version)" == "$SHARE_PICKER_VERSION-r0-g${SHARE_PICKER_COMMIT:0:7}" ]]; then
  ok "already installed: hyprland-preview-share-picker $SHARE_PICKER_VERSION"
elif is_dry_run; then
  info "would build hyprland-preview-share-picker $SHARE_PICKER_VERSION and install it to $SHARE_PICKER_BIN"
  CHANGED=$((CHANGED + 1))
else
  info "Building hyprland-preview-share-picker $SHARE_PICKER_VERSION (Ubuntu doesn't package it)"
  src="$TMP_DIR/share-picker"
  run git -c advice.detachedHead=false clone --quiet --depth 1 --branch "v$SHARE_PICKER_VERSION" \
    --recurse-submodules --shallow-submodules "$SHARE_PICKER_REPO" "$src"
  [[ "$(git -C "$src" rev-parse HEAD)" == "$SHARE_PICKER_COMMIT" ]] \
    || die "Tag v$SHARE_PICKER_VERSION isn't the pinned commit; check SHARE_PICKER_* in lib/common.sh."
  # The snapshot comes before the build dependencies, so the purge removes exactly the packages they add,
  # whether the build succeeds or not.
  before=$(installed_pkgs)
  apt_install "${SHARE_PICKER_BUILD_DEPS[@]}"
  built=1
  # cargo keeps the crates it downloads in the temp dir, which the run deletes when it ends.
  (cd "$src" && run env CARGO_HOME="$TMP_DIR/cargo" cargo build --release --locked) || built=0
  purge_pkgs_added_since "$before"
  ((built)) || die "Building hyprland-preview-share-picker failed (see above). Screen sharing still works with Hyprland's own picker."
  install_file "$src/target/release/hyprland-preview-share-picker" "$SHARE_PICKER_BIN" 0755
fi

# The config and stylesheet give the picker Omarchy's look in Noctalia's colors. The stylesheet also
# removes the GTK theme's border, which flickered at 1.33 scale.
for f in config.yaml style.css; do
  install_file "$FILES_DIR/share-picker/$f" "$SHARE_PICKER_CONF_DIR/$f" 0644
done

before=$CHANGED
install_template "$FILES_DIR/hypr/xdph.conf" "$XDPH_CONF" 0644 "" "SHARE_PICKER_BIN=$SHARE_PICKER_BIN"
# Restarting the portal ends any screen share in progress.
if ((CHANGED > before)) && systemctl --user is-active --quiet "$XDPH_SERVICE"; then
  run systemctl --user restart "$XDPH_SERVICE"
fi
