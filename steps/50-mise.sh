#!/usr/bin/env bash

# shellcheck source=../lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

if [[ -x "$MISE" ]]; then
  ok "mise installed: $("$MISE" --version)"
else
  info "Installing mise to $MISE"
  # Not piped into sh, where a cut-off download would run half a script.
  run curl -fsSL -o "$TMP_DIR/mise-install.sh" "$MISE_INSTALLER_URL"
  run sh "$TMP_DIR/mise-install.sh"
  if ! is_dry_run && [[ ! -x "$MISE" ]]; then
    die "The mise installer finished but $MISE doesn't exist."
  fi
fi

ensure_line "$HOME/.bashrc" "eval \"\$($MISE activate bash)\""

# Only missing tools, because `mise use -g name@latest` on every run would upgrade them and overwrite pins.
mise_config="${MISE_GLOBAL_CONFIG_FILE:-$HOME/.config/mise/config.toml}"
configured=$("$MISE" ls --global --json 2>/dev/null | jq -r 'keys[]' 2>/dev/null || true)
missing=()
for tool in "${MISE_TOOLS[@]}"; do
  grep -qxF "${tool%%@*}" <<<"$configured" || missing+=("$tool")
done
if ((${#missing[@]})); then
  backup_file "$mise_config"
  run "$MISE" use -g "${missing[@]}"
  if [[ " ${missing[*]} " == *" claude@"* ]]; then
    notice "Run 'claude' in a new terminal to sign in to Claude Code."
  fi
else
  ok "mise global tools configured: ${MISE_TOOLS[*]%%@*}"
fi

current=$("$MISE" settings get idiomatic_version_file_enable_tools 2>/dev/null || true)
if [[ "$current" == *dotnet* ]]; then
  ok "mise reads global.json for dotnet"
else
  backup_file "$mise_config"
  run "$MISE" settings add idiomatic_version_file_enable_tools dotnet
fi

if ((CHANGED)); then
  notice "Open a new terminal so mise activation takes effect. Run 'mise upgrade' regularly: .NET and other mise tools don't get Ubuntu's automatic security updates."
fi
