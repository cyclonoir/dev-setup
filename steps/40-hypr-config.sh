#!/usr/bin/env bash

# shellcheck source=../lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

main_conf="$HYPR_DIR/hyprland.conf"
example_conf="/usr/share/hypr/hyprland.conf"

if [[ ! -f "$main_conf" ]]; then
  [[ -f "$example_conf" ]] || is_dry_run \
    || die "Hyprland isn't installed ($example_conf is missing). Run: ./install.sh --only hyprland"
  info "No hyprland.conf yet; starting from Hyprland's default config without its keybinds"
  run mkdir -p "$HYPR_DIR"
  run sh -c "grep -vE '$HYPR_BIND_PATTERN' '$example_conf' > '$main_conf'"
fi

install_template "$FILES_DIR/hypr/dev-setup.conf" "$HYPR_MANAGED_CONF" 0644 "" \
  "HOME=$HOME" "TERMINAL=$TERMINAL_PKG" "WORK_CONF=$HYPR_WORK_CONF"
# dev-setup.conf sources the work file, so the step always writes it. Without --work the file holds only
# a comment, so a run without --work removes the work binds.
if [[ "$WORK_MACHINE" == 1 ]]; then
  install_template "$FILES_DIR/hypr/dev-setup-work.conf" "$HYPR_WORK_CONF" 0644 "" "MAIL_APP_URL=$MAIL_APP_URL"
else
  install_content "# Managed by ~/dev-setup. A run with --work puts the work binds here." "$HYPR_WORK_CONF" 0644 ""
fi
ensure_line "$main_conf" "source = $HYPR_MANAGED_CONF"
hypr_changed=$CHANGED   # before the helpers, which need no reload

helpers=("${HYPR_HELPERS[@]}")
if [[ "$WORK_MACHINE" == 1 ]]; then helpers+=("${HYPR_WORK_HELPERS[@]}"); fi
for helper in "${helpers[@]}"; do
  install_file "$FILES_DIR/bin/$helper" "$HOME/.local/bin/$helper" 0755
done

# Not applied live, because restarting logind would end every session.
before=$CHANGED
install_file "$FILES_DIR/logind/10-dev-setup-power-key.conf" "$LOGIND_POWER_KEY_CONF" 0644 sudo
if ((CHANGED > before)); then
  notice "Reboot before relying on the power button: until then it still powers off immediately instead of opening the session menu."
fi

if ((hypr_changed)); then
  if pgrep -x Hyprland >/dev/null 2>&1; then
    # The redirect sits inside sh -c so a dry run still prints the command.
    run sh -c 'hyprctl reload >/dev/null' || true
  fi
  notice "Log out and into the Hyprland session so the autostart line (Noctalia) takes effect."
fi
