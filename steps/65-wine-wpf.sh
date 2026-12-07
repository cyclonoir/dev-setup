#!/usr/bin/env bash
# Step: on a work machine (--work), wine-wpf: runs a Windows WPF (.NET) app under Wine in rootless
# Podman. wine-dotnet runs the Windows dotnet CLI in the same image, for tests that need Windows. A
# launcher's first run builds the image, so this step doesn't. The Hyprland rule that floats Wine's
# popup dialogs lives in the managed Hyprland config (hypr-config step).

# shellcheck source=../lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

if [[ "$WORK_MACHINE" != 1 ]]; then
  ok "wine-wpf skipped: work machines only (--work)"
  exit 0
fi

install_file "$FILES_DIR/bin/wine-wpf" "$WINE_WPF_BIN" 0755
install_file "$FILES_DIR/bin/wine-dotnet" "$WINE_DOTNET_BIN" 0755
install_file "$FILES_DIR/wine-wpf/Containerfile" "$WINE_WPF_DIR/Containerfile" 0644
