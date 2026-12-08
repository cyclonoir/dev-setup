#!/usr/bin/env bash

# shellcheck source=../lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

apt_install fontconfig xz-utils fonts-inter

fonts_added=0
for archive in "${!NERD_FONTS[@]}"; do
  family=${NERD_FONTS[$archive]}
  if font_installed "$family"; then
    ok "font installed: $family"
    continue
  fi
  info "Installing $family"
  # Extracted aside, then moved into place, because later runs would count a half-installed family as
  # installed.
  run curl -fsSL -o "$TMP_DIR/$archive.tar.xz" "$NERD_FONTS_URL/$archive.tar.xz"
  if ! is_dry_run; then
    mkdir -p "$TMP_DIR/$archive"
    tar -xJf "$TMP_DIR/$archive.tar.xz" -C "$TMP_DIR/$archive" || die "Downloaded $archive.tar.xz is damaged; re-run to retry."
  fi
  run mkdir -p "$FONTS_DIR"
  run rm -rf "${FONTS_DIR:?}/$archive"
  run mv "$TMP_DIR/$archive" "$FONTS_DIR/$archive"
  fonts_added=1
done

install_file "$FILES_DIR/fontconfig/50-dev-setup-monospace.conf" \
  "$HOME/.config/fontconfig/conf.d/50-dev-setup-monospace.conf" 0644

if ((fonts_added)); then
  run fc-cache -f "$FONTS_DIR"
fi
if ((CHANGED)); then
  notice "Restart open terminals to pick up JetBrainsMono Nerd Font. To update the fonts later, delete their folders in $FONTS_DIR and re-run: ./install.sh --only fonts"
fi
