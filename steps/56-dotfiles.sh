#!/usr/bin/env bash
# Step: your dotfiles, from the chezmoi repo. The first run clones it over HTTPS and applies it, which
# asks for the age passphrase once: that decrypts the key for the repo's encrypted files (SSH keys, the
# work server list). Then origin switches to SSH, through the personal.github.com host the repo's SSH
# config just set up, so you can push; so does this repo's, and GitHub's host keys go into known_hosts. From then on the dotfiles are chezmoi's to manage (chezmoi
# update, chezmoi apply); later runs of this step don't apply them again.
# Runs before the theme step, which adds its Neovim spec to the config this step brings.

# shellcheck source=../lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

chezmoi() { "$MISE" exec -- chezmoi "$@"; }

if [[ -d "$DOTFILES_SOURCE/.git" ]]; then
  ok "dotfiles source exists: $DOTFILES_SOURCE"
else
  work=false
  if [[ "$WORK_MACHINE" == 1 ]]; then work=true; fi
  run chezmoi init --promptBool "Work machine=$work" "$DOTFILES_REPO_HTTPS"
fi

# The repo's decrypt script writes the age key on the first apply, so without it the dotfiles were
# never applied here (or the passphrase was mistyped, which stops the apply before any file changes).
if [[ -f "$AGE_KEY" ]]; then
  ok "dotfiles applied before (age key present); manage them with chezmoi"
else
  if ! is_dry_run; then
    # Back up what chezmoi is about to replace, like every other file these steps change.
    while IFS= read -r target; do
      if [[ -f "$target" ]]; then backup_file "$target"; fi
    done < <(chezmoi managed --path-style absolute --include files)
  fi
  info "Applying your dotfiles: enter the age passphrase when chezmoi asks for it"
  run chezmoi apply
fi

# GitHub's host keys, so the first SSH push doesn't stop at "Host key verification failed". They come
# from GitHub's API over HTTPS (TLS vouches for them); keys already there, hashed or not, are skipped.
github_keys=$(curl -fsSL "$GITHUB_META_URL" | jq -r '.ssh_keys[]') && [[ -n "$github_keys" ]] \
  || die "Couldn't read GitHub's SSH host keys from $GITHUB_META_URL."
while IFS= read -r key; do
  if grep -qsF " $key" "$KNOWN_HOSTS"; then
    ok "known host: github.com ${key%% *}"
  else
    ensure_line "$KNOWN_HOSTS" "github.com $key"
  fi
done <<<"$github_keys"

# Switch a repo's origin from its HTTPS clone URL (with or without .git) to SSH, through the
# personal.github.com host the dotfiles' SSH config defines. Any other origin is left alone.
# Usage: origin_to_ssh NAME DIR HTTPS_URL SSH_URL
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
