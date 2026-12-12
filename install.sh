#!/usr/bin/env bash

# shellcheck source=lib/common.sh
source "$(dirname "$0")/lib/common.sh"

ALL_STEPS=(preflight base fonts hyprland share-picker browsers noctalia hypr-config webapps mise shell dotfiles theme podman wine-wpf virt greetd kerberos fingerprint umbriel)
OPTIONAL_STEPS=(fingerprint umbriel)

contains() {
  local needle=$1 item
  shift
  for item in "$@"; do [[ "$item" == "$needle" ]] && return 0; done
  return 1
}

default_steps=()
for s in "${ALL_STEPS[@]}"; do
  contains "$s" "${OPTIONAL_STEPS[@]}" || default_steps+=("$s")
done

usage() {
  cat <<EOF
Usage: ./install.sh [options]

Options:
  --only STEP[,STEP...]   Run only these steps (preflight still runs unless skipped)
  --skip STEP[,STEP...]   Skip these steps
  --with STEP[,STEP...]   Also run optional steps: fingerprint (fingerprint for sudo, admin
                          prompts and the lock screen), umbriel (extra login session to trial)
  --work                  On the work laptop, also install Edge, wine-wpf, the Outlook web app and the
                          work keybinds, and check IT's baseline without changing it
  --dry-run               Print commands instead of running them
  --switch-dm             Let the greetd step replace GDM as the login screen (takes effect on reboot)
  -h, --help              Show this help

Default steps: ${default_steps[*]}
EOF
}

only=()
skip=()
with=()
# Only options set these, so a stray export can't switch the login screen or add Microsoft's repo.
SWITCH_DM=0
WORK_MACHINE=0
while (($#)); do
  case $1 in
    --only) IFS=, read -ra only <<<"${2:?--only needs a value}"; shift 2 ;;
    --skip) IFS=, read -ra skip <<<"${2:?--skip needs a value}"; shift 2 ;;
    --with) IFS=, read -ra with <<<"${2:?--with needs a value}"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    --switch-dm) SWITCH_DM=1; shift ;;
    --work) WORK_MACHINE=1; shift ;;
    -h | --help) usage; exit 0 ;;
    *) usage >&2; die "Unknown option: $1" ;;
  esac
done
export DRY_RUN SWITCH_DM WORK_MACHINE RUN_ID
set_notices_file   # --dry-run may have just been set

steps=()
for s in "${only[@]}" "${skip[@]}" "${with[@]}"; do
  contains "$s" "${ALL_STEPS[@]}" || die "Unknown step: $s (steps: ${ALL_STEPS[*]})"
done
for s in "${ALL_STEPS[@]}"; do
  contains "$s" "${skip[@]}" && continue
  if ((${#only[@]})); then
    [[ "$s" == preflight ]] || contains "$s" "${only[@]}" "${with[@]}" || continue
  elif contains "$s" "${OPTIONAL_STEPS[@]}"; then
    contains "$s" "${with[@]}" || continue
  fi
  steps+=("$s")
done

require_not_root
rm -f "$NOTICES_FILE"
_log INFO "=== install.sh start: steps=${steps[*]} dry_run=$DRY_RUN switch_dm=$SWITCH_DM work_machine=$WORK_MACHINE ==="

if ! is_dry_run; then
  sudo -v || die "sudo is required."
  while true; do sudo -n true; sleep 60; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &
  trap 'kill $! 2>/dev/null || true; rm -rf "$TMP_DIR"' EXIT
fi

# Shown on failure too, because the next run deletes the notices and finished steps won't repeat theirs.
show_notices() {
  if [[ -s "$NOTICES_FILE" ]]; then
    info "Follow-up needed:"
    while IFS= read -r line; do printf '  - %s\n' "$line"; done <"$NOTICES_FILE"
  fi
}

for s in "${steps[@]}"; do
  printf '\n\033[1m--- %s ---\033[0m\n' "$s"
  bash "$DEV_SETUP_ROOT"/steps/[0-9][0-9]-"$s".sh || {
    show_notices
    die "Step '$s' failed. See $LOG_FILE. Fix the problem and re-run; finished steps are skipped quickly."
  }
done

printf '\n\033[1m--- done ---\033[0m\n'
show_notices
for d in "$SYSTEM_BACKUP_DIR" "$USER_BACKUP_DIR"; do
  if [[ -d "$d" ]]; then info "Originals of files changed in this run: $d"; fi
done
info "Run ./verify.sh to check the result. Log: $LOG_FILE"
