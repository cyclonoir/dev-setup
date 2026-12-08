#!/usr/bin/env bash
# Runs before the theme step, which adds its Neovim spec to the config this step brings.

# shellcheck source=../lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

chezmoi() { "$MISE" exec -- chezmoi "$@"; }

if [[ -d "$DOTFILES_SOURCE/.git" ]]; then
  ok "dotfiles source exists: $DOTFILES_SOURCE"
else
  work=false
  if [[ "$WORK_MACHINE" == 1 ]]; then work=true; fi
  # Over HTTPS, because the personal.github.com SSH host comes from the repo's own SSH config.
  run chezmoi init --promptBool "Work machine=$work" "$DOTFILES_REPO_HTTPS"
fi

# The repo's decrypt script writes the age key on the first apply, so no key means never applied.
if [[ -f "$AGE_KEY" ]]; then
  ok "dotfiles applied before (age key present); manage them with chezmoi"
else
  if ! is_dry_run; then
    while IFS= read -r target; do
      if [[ -f "$target" ]]; then backup_file "$target"; fi
    done < <(chezmoi managed --path-style absolute --include files)
  fi
  info "Applying your dotfiles: enter the age passphrase when chezmoi asks for it"
  run chezmoi apply
fi

# GitHub's host keys come from its API over HTTPS, so TLS vouches for them.
github_keys=$(curl -fsSL "$GITHUB_META_URL" | jq -r '.ssh_keys[]') && [[ -n "$github_keys" ]] \
  || die "Couldn't read GitHub's SSH host keys from $GITHUB_META_URL."
while IFS= read -r key; do
  if grep -qsF " $key" "$KNOWN_HOSTS"; then
    ok "known host: github.com ${key%% *}"
  else
    ensure_line "$KNOWN_HOSTS" "github.com $key"
  fi
done <<<"$github_keys"

origin_to_ssh() {
  local name=$1 dir=$2 https=$3 ssh=$4 origin
  origin=$(git -C "$dir" remote get-url origin 2>/dev/null || true)
  if [[ "$origin" == "$ssh" ]]; then
    ok "$name origin: $ssh"
  elif [[ "$origin" == "$https" || "$origin" == "${https%.git}" ]] || is_dry_run; then
    run git -C "$dir" remote set-url origin "$ssh"
  else
    warn "$name origin is ${origin:-not set}, not $https; left as it is."
  fi
}

origin_to_ssh dotfiles "$DOTFILES_SOURCE" "$DOTFILES_REPO_HTTPS" "$DOTFILES_REPO_SSH"
if [[ -d "$DEV_SETUP_ROOT/.git" ]]; then
  origin_to_ssh dev-setup "$DEV_SETUP_ROOT" "$DEV_SETUP_REPO_HTTPS" "$DEV_SETUP_REPO_SSH"
else
  warn "$DEV_SETUP_ROOT isn't a git clone, so its origin can't switch to SSH."
fi
