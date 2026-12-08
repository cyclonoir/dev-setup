#!/usr/bin/env bash

# shellcheck source=../lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

if [[ "$WORK_MACHINE" != 1 ]]; then
  ok "wine-wpf skipped: work machines only (--work)"
  exit 0
fi

install_file "$FILES_DIR/bin/wine-wpf" "$WINE_WPF_BIN" 0755
install_file "$FILES_DIR/bin/wine-dotnet" "$WINE_DOTNET_BIN" 0755
install_file "$FILES_DIR/wine-wpf/Containerfile" "$WINE_WPF_DIR/Containerfile" 0644
