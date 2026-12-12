#!/usr/bin/env bash

# shellcheck source=../lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

seed_file() {
  if [[ -e "$2" || -L "$2" ]]; then
    ok "exists: $2"
  else
    install_file "$1" "$2" 0644
  fi
}

toml_strings() {
  local out="" s
  for s in "$@"; do out+="${out:+, }\"$s\""; done
  printf '%s' "$out"
}

# Noctalia adds its include line only to configs that exist, so create them before the managed config.
seed_file "$FILES_DIR/foot/foot.ini" "$FOOT_CONF"
seed_file "$FILES_DIR/btop/btop.conf" "$BTOP_CONF"
tmux_conf=$(tmux_conf_file)
seed_file "$FILES_DIR/tmux/tmux.conf" "$tmux_conf"

install_file "$FILES_DIR/bin/dev-theme-sync" "$THEME_HELPER" 0755
# Creating ~/.config/nvim here would make `git clone <your config> ~/.config/nvim` fail.
if [[ -d "$NVIM_PLUGINS_DIR" ]]; then
  install_file "$FILES_DIR/nvim/noctalia-theme.lua" "$NVIM_THEME_SPEC" 0644
  if leftovers=$(omarchy_nvim_leftovers); then
    notice "Neovim: delete Omarchy's theme files from $NVIM_PLUGINS_DIR (${leftovers//$'\n'/, }); noctalia-theme.lua replaces them, and theme.lua points at a file that only exists on Omarchy."
  fi
else
  notice "Neovim won't follow the palette yet: it needs a lazy.nvim config with a lua/plugins folder in ~/.config/nvim (LazyVim's starter has one). Set that up, then run: ./install.sh --only theme"
fi

foot_before_1_26() {
  local v
  v=$(foot --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n1)
  [[ -n "$v" ]] && ! dpkg --compare-versions "$v" ge 1.26
}

builtin=("${NOCTALIA_BUILTIN_TEMPLATES[@]}")
install_file "$FILES_DIR/bottom/bottom.toml" "$BOTTOM_TEMPLATE" 0644
user_templates="
# bottom's config can't include a theme file, so Noctalia renders all of it.
[theme.templates.user.bottom]
input_path = \"$BOTTOM_TEMPLATE\"
output_path = \"\$XDG_CONFIG_HOME/bottom/bottom.toml\""
if have foot && foot_before_1_26 && [[ " ${builtin[*]} " == *" foot "* ]]; then
  [[ -f "$NOCTALIA_FOOT_TEMPLATE_DIR/foot" ]] \
    || die "Noctalia's foot template isn't at $NOCTALIA_FOOT_TEMPLATE_DIR/foot; check NOCTALIA_FOOT_TEMPLATE_DIR in lib/common.sh."
  # Assigned first, not passed to install_content as $(...), so a failed sed stops the step.
  foot_template=$(sed 's/^\[colors-dark\]$/[colors]/' "$NOCTALIA_FOOT_TEMPLATE_DIR/foot")
  install_content "$foot_template" "$FOOT_LEGACY_TEMPLATE" 0644
  kept=()
  for id in "${builtin[@]}"; do [[ "$id" == foot ]] || kept+=("$id"); done
  builtin=("${kept[@]}")
  user_templates+="

# foot before 1.26 reads [colors], not the built-in template's [colors-dark], so this copy of it with
# the section renamed stands in (same output file and include line).
[theme.templates.user.foot]
input_path = \"$FOOT_LEGACY_TEMPLATE\"
output_path = \"\$XDG_CONFIG_HOME/foot/themes/noctalia\"
post_hook = \"bash '$NOCTALIA_FOOT_TEMPLATE_DIR/apply.sh'\""
fi

has_images() { [[ -n "$(find "$1" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' \) -print -quit 2>/dev/null)" ]]; }

# Unpacked aside, then moved into place, because later runs would take a half-filled folder as done.
wallpapers_added=0
if has_images "$WALLPAPER_DIR"; then
  ok "wallpapers present: $WALLPAPER_DIR"
elif is_dry_run; then
  info "would download wallpapers from $WALLPAPER_ARCHIVE_URL into $WALLPAPER_DIR"
  CHANGED=$((CHANGED + 1))
else
  info "Downloading wallpapers into $WALLPAPER_DIR"
  run curl -fsSL -o "$TMP_DIR/walls.tar.gz" "$WALLPAPER_ARCHIVE_URL"
  mkdir -p "$TMP_DIR/walls" "$TMP_DIR/walls-flat"
  tar -xzf "$TMP_DIR/walls.tar.gz" -C "$TMP_DIR/walls" --strip-components=1 \
    || die "The downloaded wallpaper archive is damaged; re-run to retry."
  skip=()
  for s in "${WALLPAPER_SKIP[@]}"; do skip+=(-path "$TMP_DIR/walls/$s" -prune -o); done
  while IFS= read -r -d '' f; do
    [[ ! -e "$TMP_DIR/walls-flat/${f##*/}" ]] || die "Two wallpapers are named ${f##*/}; can't flatten them into one folder."
    mv -n "$f" "$TMP_DIR/walls-flat/"
  done < <(find "$TMP_DIR/walls" "${skip[@]}" -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' \) -print0)
  has_images "$TMP_DIR/walls-flat" || die "The wallpaper archive has no images; check WALLPAPER_ARCHIVE_URL in lib/common.sh."
  run mkdir -p "$WALLPAPER_DIR"
  run find "$TMP_DIR/walls-flat" -maxdepth 1 -type f -exec mv -n -t "$WALLPAPER_DIR" {} +
  ok "wallpapers: $(find "$WALLPAPER_DIR" -maxdepth 1 -type f | wc -l) in $WALLPAPER_DIR"
  wallpapers_added=1
fi

# Removed before the managed config goes in, because Noctalia's polkit agent only registers while the
# session has no agent.
if pkg_installed "$POLKIT_AGENT_REPLACED_PKG"; then
  info "Removing $POLKIT_AGENT_REPLACED_PKG: Noctalia's polkit agent answers admin password prompts instead"
  run systemctl --user stop "$POLKIT_AGENT_REPLACED_PKG.service" || true
  sudo_run env DEBIAN_FRONTEND=noninteractive apt-get purge -y "$POLKIT_AGENT_REPLACED_PKG"
fi

builtin_ids=$(toml_strings "${builtin[@]}")
community_ids=$(toml_strings "${NOCTALIA_COMMUNITY_TEMPLATES[@]}")
before=$CHANGED
font_scale=$NOCTALIA_FONT_SCALE
if [[ "$WORK_MACHINE" == 1 ]]; then font_scale=$NOCTALIA_FONT_SCALE_WORK; fi
install_template "$FILES_DIR/noctalia/dev-setup.toml" "$NOCTALIA_MANAGED_CONF" 0644 "" \
  "FONT_SCALE=$font_scale" "PALETTE=$NOCTALIA_PALETTE" "BUILTIN_IDS=$builtin_ids" "COMMUNITY_IDS=$community_ids" "USER_TEMPLATES=$user_templates" \
  "THEME_HELPER=$THEME_HELPER" "WALLPAPER_DIR=$WALLPAPER_DIR" "WALLPAPER_INTERVAL=$WALLPAPER_INTERVAL_SECONDS"
conf_changed=$((CHANGED > before))

if have noctalia && ! is_dry_run; then
  noctalia_config_clean "$NOCTALIA_MANAGED_CONF" \
    || die "Noctalia doesn't accept everything in $NOCTALIA_MANAGED_CONF (see above); check the theme settings in lib/common.sh."
  ok "Noctalia accepts $NOCTALIA_MANAGED_CONF"
fi

# Noctalia's hooks only fire on the next palette change, so apply the templates and record it now.
if ((CHANGED)) && pgrep -x noctalia >/dev/null 2>&1; then
  run sh -c 'noctalia msg templates-apply >/dev/null' || true
  run "$THEME_HELPER" || true
fi
if ((wallpapers_added)) && pgrep -x noctalia >/dev/null 2>&1; then
  run sh -c 'noctalia msg wallpaper-random >/dev/null' || true
fi

if ((conf_changed)); then
  notice "Claude Code: once Noctalia has run, choose Noctalia in /theme (one time; it follows the palette after that)."
fi
