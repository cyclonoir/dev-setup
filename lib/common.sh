#!/usr/bin/env bash
# Shared constants and helpers for dev-setup. Sourced by install.sh, verify.sh and every step.
# shellcheck disable=SC2034  # constants are used by the scripts that source this file

set -euo pipefail

# --- Constants (edit these for a different user or machine) ---------------------------------

# The account running the scripts, AD or local (they refuse to run as root). Every per-user change
# goes to this account's $HOME, so it can't be overridden to point somewhere else.
DEV_USER="$(id -un)"
TERMINAL_PKG="foot"
UBUNTU_VERSION_ID="26.04"
UBUNTU_CODENAME="resolute"
GREETER_SESSION="Hyprland"
# claude = Claude Code (aqua:anthropics/claude-code release binaries). tree-sitter is the CLI LazyVim's
# nvim-treesitter needs (Ubuntu's is too old); dotnet:csharpier is the C# formatter, a .NET tool.
# docker-compose is Docker's release binary. `podman compose` prefers it to podman-compose, which lacks
# `up --wait`. docker-compose drives Podman through podman.socket, which the podman step enables.
MISE_TOOLS=(neovim@latest node@lts go@latest dotnet@10 gh@latest claude@latest chezmoi@latest tree-sitter@latest dotnet:csharpier@latest uv@latest atuin@latest vivid@latest docker-compose@latest)
# Theme step: the Noctalia palette (a community palette: https://api.noctalia.dev/palettes; Everforest
# matches Omarchy's) and the app templates Noctalia renders it into. Built-in template IDs:
# `noctalia theme --list-templates`; community IDs: github.com/noctalia-dev/community-templates.
# gtk3 and gtk4 share one hook that fails unless both are rendered: keep both or neither.
# Neovim doesn't use a template: files/nvim/noctalia-theme.lua maps each palette to a real colorscheme.
NOCTALIA_PALETTE="Everforest"
NOCTALIA_BUILTIN_TEMPLATES=(foot hyprland gtk3 gtk4 btop)
NOCTALIA_COMMUNITY_TEMPLATES=(tmux claude-code)
# Wallpapers Noctalia rotates through: Apeiros-46B/everforest-walls (archived, so pinned to its last
# commit), flattened into one folder, without the subfolders named in WALLPAPER_SKIP. Downloaded only
# while the folder has no images; after that it's yours to curate.
WALLPAPER_DIR="$HOME/Pictures/wallpapers/everforest"
WALLPAPER_ARCHIVE_URL="https://codeload.github.com/Apeiros-46B/everforest-walls/tar.gz/8f538b4e34a880748a471dc4c7aade6e29982417"
WALLPAPER_SKIP=(awesomewm)
WALLPAPER_INTERVAL_SECONDS=1800   # a random one from the folder every 30 minutes

# git-delta is the pager your gitconfig names (delta); git-lfs and lazygit are used by git and Neovim.
# libicu78 is the ICU library mise's .NET needs (dotnet aborts without it; minimal installs lack it).
# python3-venv is what `python3 -m venv` needs: Neovim's Mason installs its Python-based tools into venvs.
PKGS_BASE=(build-essential git git-lfs git-delta lazygit libicu78 python3-venv curl ca-certificates gpg jq unzip ripgrep fd-find tmux btop)
# The tools your fish config sets up or calls (7zip for zipdir). atuin and vivid come from mise instead:
# Ubuntu's atuin uses `bind -k`, which fish 4 removed, and its vivid lacks the ansi theme.
PKGS_SHELL=(fish starship zoxide eza bat fzf 7zip)
PKGS_SHELL_AD=(sssd-tools)   # sss_override, which sets an AD (SSSD) account's login shell
PKGS_HYPRLAND=(hyprland xdg-desktop-portal-hyprland wl-clipboard brightnessctl "$TERMINAL_PKG")
# Admin password prompts (polkit) come from Noctalia's own agent, turned on in the managed config, so
# they match the shell. polkit takes one agent per session, and this unstyled Qt one starts with every
# graphical session once installed, so the theme step removes it.
POLKIT_AGENT_REPLACED_PKG="hyprpolkitagent"
# Hyprland 0.53 warns at every start without hyprland-guiutils (its own dialogs: "app not responding",
# permission prompts), which Ubuntu only packages from 26.10 on. On 26.04 the hyprland step rebuilds
# the 26.10 source package against 26.04's libraries. The ~devsetup suffix sorts below the archive's
# own build, so a release upgrade replaces it. Checksums are of the files below in Ubuntu's archive.
GUIUTILS_PKG="hyprland-guiutils"
GUIUTILS_UPSTREAM="0.2.2"
GUIUTILS_SRC_VERSION="0.2.2-1build1"
GUIUTILS_LOCAL_VERSION="${GUIUTILS_SRC_VERSION}~devsetup1"
GUIUTILS_POOL_URL="http://archive.ubuntu.com/ubuntu/pool/universe/h/hyprland-guiutils"
declare -A GUIUTILS_SOURCES=(
  [hyprland-guiutils_0.2.2-1build1.dsc]=c9ca5ab193e16d9c659fec6a2ebff6c8ec8ed8df43afaa9b55e6b98198bb322b
  [hyprland-guiutils_0.2.2.orig.tar.gz]=1f2d7ea957061137bdb3c2831ff48fe4877a1ecadfc5e6c5647a20722034080d
  [hyprland-guiutils_0.2.2-1build1.debian.tar.xz]=d26f5fb600947b88ac31bd91d20cab8958bda004b7dcfd85812ee465a25cc49d
)
PKGS_BROWSERS=(vivaldi-stable)
PKGS_WORK_BROWSERS=(microsoft-edge-stable)   # only with --work (work laptop)
PKGS_NOCTALIA=(noctalia)
PKGS_PODMAN=(podman podman-compose uidmap)
# Ubuntu confines Podman under its own AppArmor profile, and pasta's profile doesn't accept signals
# from it. Removing a container's network then fails with "rootless netns: kill network process:
# permission denied" and leaves the container behind (LP: #2154379). The podman step adds this rule
# to the profile until Ubuntu ships a fix.
PASTA_APPARMOR_PROFILE="/etc/apparmor.d/usr.bin.pasta"
PASTA_PODMAN_SIGNAL_RULE="signal (receive) peer=podman,"
# Podman reads containers.conf.d drop-ins after containers.conf, so engine options go here and
# containers.conf stays yours.
CONTAINERS_DROPIN="$HOME/.config/containers/containers.conf.d/dev-setup.conf"
# wine-wpf step (work laptop, --work): the wine-wpf launcher runs a Windows WPF app under Wine in
# rootless Podman, building its image from the Containerfile in WINE_WPF_DIR on first use.
WINE_WPF_BIN="$HOME/.local/bin/wine-wpf"
WINE_DOTNET_BIN="$HOME/.local/bin/wine-dotnet"
WINE_WPF_DIR="$HOME/.local/share/wine-wpf"
# webapps step: dev-webapp makes a website a launcher app (a Vivaldi --app window, as Omarchy's web
# apps are). A work machine (--work) starts with this mail app, and the keymap's SUPER+SHIFT+E (Email,
# Omarchy's key) opens its URL the same way on any machine. Hyprland reads a # in the URL as a comment.
WEBAPP_BIN="$HOME/.local/bin/dev-webapp"
MAIL_APP_NAME="Outlook"
MAIL_APP_URL="https://outlook.office.com/mail/"
MAIL_APP_ICON_URL="https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/png/microsoft-outlook.png"
PKGS_VIRT=(qemu-system-x86 libvirt-daemon-system libvirt-clients virt-manager ovmf swtpm swtpm-tools cpu-checker)
PKGS_GREETD=(greetd noctalia-greeter)
PKGS_FPRINTD=(fprintd)                 # the service; installed first so the reader can be checked
PKGS_FPRINTD_PAM=(libpam-fprintd)      # the PAM module; only once a reader is confirmed
# Added to sudo and polkit-1 only: a finger, or the password after 10 seconds or 2 failed tries.
FPRINT_PAM_LINE="auth    sufficient    pam_fprintd.so max-tries=2 timeout=10"
FPRINT_PAM_PATTERN='^[^#]*pam_fprintd\.so'   # an active (uncommented) pam_fprintd line
FPRINT_ENROLLED_PATTERN='^ +- #[0-9]+:'      # an enrolled finger in fprintd-list output
# gnome-keyring lines in greetd's PAM file; -? also matches PAM's "-auth" form (skipped if missing).
KEYRING_AUTH_PATTERN='^-?auth[[:space:]].*pam_gnome_keyring\.so'
KEYRING_SESSION_PATTERN='^-?session[[:space:]].*pam_gnome_keyring\.so'

NOCTALIA_KEYRING_URL="https://pkg.noctalia.dev/deb/nickh-archive-keyring.deb"
NOCTALIA_KEYRING_PKG="nickh-archive-keyring"
NOCTALIA_SOURCES_FILE="/etc/apt/sources.list.d/noctalia-${UBUNTU_CODENAME}.sources"

VIVALDI_KEY_URL="https://repo.vivaldi.com/archive/linux_signing_key.pub"
VIVALDI_KEYRING="/usr/share/keyrings/vivaldi-browser.gpg"
VIVALDI_LIST="/etc/apt/sources.list.d/vivaldi.list"
EDGE_KEY_URL="https://packages.microsoft.com/keys/microsoft.asc"
EDGE_KEYRING="/usr/share/keyrings/microsoft-edge.gpg"
EDGE_LIST="/etc/apt/sources.list.d/microsoft-edge.list"

NERD_FONTS_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download"
declare -A NERD_FONTS=([JetBrainsMono]="JetBrainsMono Nerd Font" [NerdFontsSymbolsOnly]="Symbols Nerd Font")
FONTS_DIR="$HOME/.local/share/fonts"

MISE="$HOME/.local/bin/mise"
MISE_INSTALLER_URL="https://mise.run"
# fish loads conf.d before config.fish, so this file sets up mise and starship and config.fish stays yours.
FISH_DROPIN="$HOME/.config/fish/conf.d/dev-setup.fish"
LOGIN_SHELL="/usr/bin/fish"
# Your chezmoi dotfiles: cloned over HTTPS (the repo is public), then pushed and pulled over SSH through
# the personal.github.com host that the repo's own SSH config defines.
DOTFILES_REPO_HTTPS="https://github.com/cyclonoir/dotfiles_chezmoi.git"
DOTFILES_REPO_SSH="git@personal.github.com:cyclonoir/dotfiles_chezmoi.git"
DOTFILES_SOURCE="$HOME/.local/share/chezmoi"
# This repo, switched to SSH the same way (it's cloned over HTTPS to bootstrap a machine).
DEV_SETUP_REPO_HTTPS="https://github.com/cyclonoir/dev-setup.git"
DEV_SETUP_REPO_SSH="git@personal.github.com:cyclonoir/dev-setup.git"
# SSH checks GitHub's host key against this file. The keys come from GitHub's API, over HTTPS.
KNOWN_HOSTS="$HOME/.ssh/known_hosts"
GITHUB_META_URL="https://api.github.com/meta"
# The age identity that decrypts the repo's encrypted files; the repo writes it on the first apply.
AGE_KEY="$HOME/.config/chezmoi/key.txt"
HYPR_HELPERS=(dev-hypr-keybinds dev-hypr-pop dev-hypr-gaps dev-hypr-zoom dev-hypr-lid dev-hypr-terminal-cwd)
LOGIND_POWER_KEY_CONF="/etc/systemd/logind.conf.d/10-dev-setup-power-key.conf"
HYPR_DIR="$HOME/.config/hypr"
HYPR_MANAGED_CONF="$HYPR_DIR/dev-setup.conf"
HYPR_BIND_PATTERN='^[[:space:]]*bind[a-z]*[[:space:]]*='   # a keybinding line in a Hyprland config
# Noctalia merges every *.toml in its config folder in name order, later files winning: the 00- prefix
# lets your own config.toml (or any other file there) override this one.
NOCTALIA_MANAGED_CONF="$HOME/.config/noctalia/00-dev-setup.toml"
FOOT_CONF="$HOME/.config/foot/foot.ini"
# Noctalia's built-in foot template writes [colors-dark], a section foot only knows from 1.26 on
# (1.25 calls it [colors] and rejects the file). On older foot, the theme step replaces it with a
# user template: this copy of the shipped one, with the section renamed. Not a .toml file, since
# Noctalia loads every *.toml in its config folder as config.
NOCTALIA_FOOT_TEMPLATE_DIR="/usr/share/noctalia/assets/templates/foot"
FOOT_LEGACY_TEMPLATE="$HOME/.config/noctalia/templates/foot-colors"
BTOP_CONF="$HOME/.config/btop/btop.conf"
# Run by Noctalia's hooks: records the palette for Neovim, whose theme spec lives in its plugins folder
# (a lazy.nvim config that imports lua/plugins, as LazyVim's starter does).
THEME_HELPER="$HOME/.local/bin/dev-theme-sync"
NVIM_PLUGINS_DIR="$HOME/.config/nvim/lua/plugins"
NVIM_THEME_SPEC="$NVIM_PLUGINS_DIR/noctalia-theme.lua"
# noctalia-greeter ships this greetd config and points greetd.service at it with a drop-in, so
# /etc/greetd/config.toml is never read.
GREETD_CONF="/etc/greetd/noctalia-greeter.toml"
GREETER_CONF="/var/lib/noctalia-greeter/greeter.toml"
GREETD_PAM="/etc/pam.d/greetd"
DISPLAY_MANAGER_LINK="/etc/systemd/system/display-manager.service"
DEFAULT_DM_FILE="/etc/X11/default-display-manager"

# --- Paths and run state --------------------------------------------------------------------

DEV_SETUP_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FILES_DIR="$DEV_SETUP_ROOT/files"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/dev-setup"
LOG_FILE="$STATE_DIR/install.log"
PALETTE_STATE_FILE="$STATE_DIR/palette"   # written by dev-theme-sync; Neovim watches it

# install.sh exports these to the steps; it sets SWITCH_DM and WORK_MACHINE only from its options.
DRY_RUN="${DRY_RUN:-0}"
SWITCH_DM="${SWITCH_DM:-0}"
WORK_MACHINE="${WORK_MACHINE:-0}"
# One ID per install.sh run (exported by it). Backups for the run go under a folder with this name.
RUN_ID="${RUN_ID:-$(date +%Y%m%d-%H%M%S)}"
USER_BACKUP_DIR="$STATE_DIR/backups/$RUN_ID"
SYSTEM_BACKUP_DIR="/var/backups/dev-setup/$RUN_ID"

# Dry runs keep their own notices, so they never clobber the follow-ups from the last real run.
set_notices_file() {
  NOTICES_FILE="$STATE_DIR/notices"
  if [[ "$DRY_RUN" == 1 ]]; then NOTICES_FILE="$STATE_DIR/notices.dry-run"; fi
}
set_notices_file

# CHANGED counts the changes this step has made through run/sudo_run and ensure_line (in a dry run,
# the changes it would make). Steps test ((CHANGED)), or compare it with a saved value, to print
# follow-up notices only when something changed. apt-get update counts too, so a step that reads
# CHANGED must not call apt_update unconditionally.
CHANGED=0

mkdir -p "$STATE_DIR"

# Scratch space for this process, removed on exit. Steps use it and must not set their own EXIT trap.
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

# --- Logging --------------------------------------------------------------------------------

_log() {
  local level=$1
  shift
  printf '%s [%s] %s\n' "$(date '+%F %T')" "$level" "$*" >>"$LOG_FILE"
}
info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; _log INFO "$*"; }
ok()   { printf '\033[1;32m ok\033[0m %s\n' "$*"; _log OK "$*"; }
warn() { printf '\033[1;33m !!\033[0m %s\n' "$*" >&2; _log WARN "$*"; }
die()  { printf '\033[1;31merr\033[0m %s\n' "$*" >&2; _log ERROR "$*"; exit 1; }

# Record something the user must do after the run (log out, reboot, a manual step). Also logged:
# the notices file is replaced on the next run, and some notices (greetd's rollback) matter later.
notice() {
  touch "$NOTICES_FILE"
  grep -qxF -- "$*" "$NOTICES_FILE" && return 0
  printf '%s\n' "$*" >>"$NOTICES_FILE"
  _log NOTICE "$*"
}

# --- Command execution ----------------------------------------------------------------------

is_dry_run() { [[ "$DRY_RUN" == 1 ]]; }

# Run a command, or only print it in dry-run mode. Either way it counts as a change.
run() {
  CHANGED=$((CHANGED + 1))
  if is_dry_run; then
    printf '\033[2m[dry-run]\033[0m %s\n' "$(printf '%q ' "$@")"
    return 0
  fi
  _log RUN "$*"
  "$@"
}

sudo_run() { run sudo "$@"; }

have() { command -v "$1" >/dev/null 2>&1; }

# Prefix for reading a file that may be root-only: `sudo -n` when sudo is already unlocked (install.sh
# unlocks it for real runs), otherwise a plain read, so dry runs never prompt for a password.
# Usage: read_prefix sudo|"" → sets the global READ_PREFIX array.
read_prefix() {
  READ_PREFIX=()
  if [[ "${1:-}" == sudo ]] && sudo -n true 2>/dev/null; then READ_PREFIX=(sudo -n); fi
}

# --- Checks ---------------------------------------------------------------------------------

require_not_root() {
  [[ $EUID -ne 0 ]] || die "Run as your normal user, not root. Steps use sudo where needed."
}

require_ubuntu() {
  local id="" version_id="" pretty_name="unknown"
  # Sourced in a subshell, so its UBUNTU_CODENAME doesn't overwrite ours.
  # shellcheck source=/dev/null
  [[ -r /etc/os-release ]] && IFS='|' read -r id version_id pretty_name \
    < <(. /etc/os-release && printf '%s|%s|%s\n' "${ID:-}" "${VERSION_ID:-}" "${PRETTY_NAME:-unknown}")
  if [[ "$id" == ubuntu && "$version_id" == "$UBUNTU_VERSION_ID" ]]; then
    return 0
  fi
  if [[ "${FORCE_OS:-0}" == 1 ]]; then
    warn "Expected Ubuntu $UBUNTU_VERSION_ID, found $pretty_name. Continuing because FORCE_OS=1."
    return 0
  fi
  die "Expected Ubuntu $UBUNTU_VERSION_ID, found $pretty_name."
}

CHECK_PASS=0
CHECK_WARN=0
CHECK_FAIL=0

# Run a check command and report it. A failing "warn" check is reported but not counted as a failure.
# Usage: check fail|warn "description" command [args...]
check() {
  local level=$1 desc=$2
  shift 2
  if "$@" >/dev/null 2>&1; then
    ok "$desc"
    CHECK_PASS=$((CHECK_PASS + 1))
  elif [[ "$level" == warn ]]; then
    warn "$desc"
    CHECK_WARN=$((CHECK_WARN + 1))
  else
    printf '\033[1;31mFAIL\033[0m %s\n' "$desc"
    _log FAIL "$desc"
    CHECK_FAIL=$((CHECK_FAIL + 1))
  fi
}

# IT's compliance baseline on a work machine: only ever checked, never changed. Missing items warn.
# Used by preflight (install.sh --work) and by verify.sh --work.
check_it_baseline() {
  check warn "Disk encrypted (LUKS)" bash -c 'lsblk -rno FSTYPE | grep -qx crypto_LUKS'
  check warn "Domain joined (realm list)" bash -c 'realm list --name-only | grep -q .'
  check warn "Sophos running (sophos-spl)" systemctl is-active --quiet sophos-spl
  check warn "Nessus Agent running (nessusagent)" systemctl is-active --quiet nessusagent
  check warn "FortiClient installed" pkg_installed forticlient
  check warn "GNOME installed (fallback session for IT and FortiClient)" pkg_installed gnome-shell
}

# The unit behind display-manager.service (e.g. gdm.service, greetd.service), or nothing. This is
# what actually starts at boot; `systemctl is-enabled gdm3` can't tell, because gdm3 is an alias.
active_display_manager() {
  local target
  target=$(readlink -f "$DISPLAY_MANAGER_LINK" 2>/dev/null) || return 0
  [[ -e "$target" ]] && basename "$target"
  return 0
}

# grep without -q: an early exit would SIGPIPE fc-list, which pipefail reports as "not found".
font_installed() { fc-list : family 2>/dev/null | grep -F "$1" >/dev/null; }

# --- Packages -------------------------------------------------------------------------------

pkg_installed() { dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep 'install ok installed' >/dev/null; }

# True if apt knows an installable version of the package (i.e. its repo's lists are present).
pkg_has_candidate() {
  local candidate
  candidate=$(apt-cache policy "$1" 2>/dev/null | awk '/Candidate:/ { print $2; exit }')
  [[ -n "$candidate" && "$candidate" != "(none)" ]]
}

apt_update() { sudo_run apt-get update; }

# Install only the packages that aren't installed yet. Refreshes the package lists first if one has
# no install candidate (its repo was just added, or an earlier apt-get update failed), so steps that
# add a repo don't run apt-get update themselves.
apt_install() {
  local missing=() p
  for p in "$@"; do
    pkg_installed "$p" || missing+=("$p")
  done
  if ((${#missing[@]} == 0)); then
    ok "already installed: $*"
    return 0
  fi
  for p in "${missing[@]}"; do
    if ! pkg_has_candidate "$p"; then
      apt_update
      break
    fi
  done
  info "installing: ${missing[*]}"
  sudo_run env DEBIAN_FRONTEND=noninteractive apt-get install -y "${missing[@]}"
}

# --- Files ----------------------------------------------------------------------------------

# Back up PATH once per run, before its first change, into a per-run folder outside the directory
# tools read (so no stray *.bak files in /etc/apt/preferences.d or /etc/pam.d). Symlinks are
# followed, so a stowed dotfile is copied, not just its link. BACKED_UP covers dry runs, which copy
# nothing, so they show each backup once too. Usage: backup_file PATH [sudo]
declare -A BACKED_UP=()
backup_file() {
  local path=$1 use_sudo=${2:-} base dest
  [[ -e "$path" ]] || return 0
  if [[ "$use_sudo" == sudo ]]; then base=$SYSTEM_BACKUP_DIR; else base=$USER_BACKUP_DIR; fi
  dest="$base$(readlink -f "$path")"
  [[ -e "$dest" || -n "${BACKED_UP[$dest]:-}" ]] && return 0
  BACKED_UP[$dest]=1
  local pre=()
  [[ "$use_sudo" == sudo ]] && pre=(sudo)
  run "${pre[@]}" mkdir -p "$(dirname "$dest")"
  run "${pre[@]}" cp -aL "$path" "$dest"
}

# Install SRC at DEST only if the content differs, backing up the old DEST first. In a dry run,
# show the diff. The new file goes to a dot-file beside DEST and is renamed over it: `install` alone
# writes DEST in place, so an interrupted run could leave /etc/pam.d/sudo empty and lock out sudo.
# Usage: install_file SRC DEST MODE [sudo]
install_file() {
  local src=$1 dest=$2 mode=$3 use_sudo=${4:-}
  local new="${dest%/*}/.${dest##*/}.dev-setup-new" pre=()
  [[ "$use_sudo" == sudo ]] && pre=(sudo)
  read_prefix "$use_sudo"
  if "${READ_PREFIX[@]}" test -f "$dest" && "${READ_PREFIX[@]}" cmp -s "$src" "$dest"; then
    ok "unchanged: $dest"
    return 0
  fi
  if is_dry_run; then
    if "${READ_PREFIX[@]}" test -f "$dest"; then
      "${READ_PREFIX[@]}" diff -u "$dest" "$src" | sed 's/^/    /' || true
    else
      sed 's/^/    + /' "$src"
    fi
  fi
  backup_file "$dest" "$use_sudo"
  run "${pre[@]}" install -D -m "$mode" "$src" "$new"
  run "${pre[@]}" mv -f "$new" "$dest"
  if is_dry_run; then ok "would write: $dest"; else ok "wrote: $dest"; fi
}

# Install CONTENT plus a newline at DEST, like install_file. Never pass CONTENT as a $(...) that can
# fail: set -e doesn't catch a failed substitution used as an argument, so the file would be written
# with whatever the substitution printed. Usage: install_content CONTENT DEST MODE [sudo]
install_content() {
  local tmp
  tmp=$(mktemp -p "$TMP_DIR")
  printf '%s\n' "$1" >"$tmp"
  install_file "$tmp" "${@:2}"
}

# Install a template with its @KEY@ placeholders replaced.
# Usage: install_template TEMPLATE DEST MODE sudo|"" KEY=VALUE...
install_template() {
  local content kv
  content=$(<"$1")
  for kv in "${@:5}"; do
    # Quoted replacement: with bash 5.2+ patsub_replacement, an unquoted & would expand to the match.
    content=${content//"@${kv%%=*}@"/"${kv#*=}"}
  done
  install_content "$content" "$2" "$3" "$4"
}

# Append LINE to a user file unless an identical line exists. Adds a newline first if the file doesn't
# end in one, so the line isn't glued onto the last line. Appends with >> rather than install_file,
# which would replace a stowed (symlinked) dotfile with a plain file. Usage: ensure_line FILE LINE
ensure_line() {
  local file=$1 line=$2
  if grep -qxsF -- "$line" "$file"; then
    ok "already in $file: $line"
    return 0
  fi
  backup_file "$file"
  CHANGED=$((CHANGED + 1))   # appended with >> below, not through run
  if is_dry_run; then
    printf '\033[2m[dry-run]\033[0m append to %s: %s\n' "$file" "$line"
    return 0
  fi
  mkdir -p "$(dirname "$file")"
  if [[ -s "$file" && -n "$(tail -c1 "$file")" ]]; then printf '\n' >>"$file"; fi
  printf '%s\n' "$line" >>"$file"
  _log RUN "append to $file: $line"
  ok "added to $file: $line"
}

# True if Noctalia accepts config FILE with no warnings, printing its diagnostics otherwise.
# `noctalia config validate` exits 0 for unknown keys and invalid values (it only warns about
# them, and Noctalia then ignores them), so the exit code alone would let a typo through.
noctalia_config_clean() {
  local out
  if ! out=$(noctalia config validate "$1" 2>&1) || grep -qE '^WARN|[1-9][0-9]* warning' <<<"$out"; then
    printf '%s\n' "$out" >&2
    return 1
  fi
}

# Omarchy's Neovim theme files, in a config copied over from Omarchy: theme.lua (a link to the current
# Omarchy theme's spec, missing here) and the plugin that reloads it, which would fight noctalia-theme.lua.
omarchy_nvim_leftovers() {
  local f found=()
  for f in theme.lua omarchy-theme-hotreload.lua; do
    if [[ -e "$NVIM_PLUGINS_DIR/$f" || -L "$NVIM_PLUGINS_DIR/$f" ]]; then found+=("$f"); fi
  done
  ((${#found[@]})) && printf '%s\n' "${found[@]}"
}

# The tmux config that tmux, and Noctalia's tmux template, use: ~/.tmux.conf if it exists, else the
# XDG one.
tmux_conf_file() {
  if [[ -f "$HOME/.tmux.conf" ]]; then
    printf '%s\n' "$HOME/.tmux.conf"
  else
    printf '%s\n' "$HOME/.config/tmux/tmux.conf"
  fi
}

# Add LINE before or after the first exact ANCHOR line of a PAM file, unless a line matching
# PRESENT_REGEX exists. A service with only a vendor file in /usr/lib/pam.d gets an edited copy in
# /etc (which overrides the vendor file from then on). ANCHOR and LINE must not contain / & or regex
# metacharacters. The sed output goes to a temp file; never pass it as a $(...) argument.
# Usage: pam_insert FILE PRESENT_REGEX before|after ANCHOR LINE
pam_insert() {
  local file=$1 present=$2 where=$3 anchor=$4 line=$5 src=$1 tmp
  [[ -f "$src" ]] || src=/usr/lib/pam.d/${file##*/}
  if grep -qsE "$present" "$src"; then
    ok "$file already has: $line"
    return 0
  fi
  if ! grep -qxsF "$anchor" "$src"; then
    warn "No '$anchor' line in $src; add this by hand: $line"
    return 0
  fi
  tmp=$(mktemp -p "$TMP_DIR")
  if [[ "$where" == before ]]; then
    sed "0,/^${anchor}\$/s//${line}\n&/" "$src" >"$tmp"
  else
    sed "0,/^${anchor}\$/s//&\n${line}/" "$src" >"$tmp"
  fi
  install_file "$tmp" "$file" 0644 sudo
}

# --- Users and groups -----------------------------------------------------------------------

# True if USER is in the member list of local GROUP (what gpasswd -a adds to). Not `id -nG`: on an AD
# account it exits non-zero when one of the groups has no name, and group names there contain spaces
# ("domain users"), so its output can't be split into names. Usage: user_in_group USER GROUP
user_in_group() { getent group "$2" | cut -d: -f4 | tr ',' '\n' | grep -xF "$1" >/dev/null; }

# True if DEV_USER is a local account (in /etc/passwd), false for an AD (SSSD) one.
is_local_account() { awk -F: -v u="$DEV_USER" '$1 == u { f = 1 } END { exit !f }' /etc/passwd; }

# DEV_USER's login shell as the system resolves it: /etc/passwd for a local account, SSSD for AD.
login_shell() { getent passwd "$DEV_USER" | cut -d: -f7; }

# True if a subuid/subgid FILE has a range for DEV_USER: exact match on the user's name or numeric ID
# (both forms are valid in these files). Usage: subid_has_range FILE
subid_has_range() {
  [[ -f "$1" ]] && awk -F: -v u="$DEV_USER" -v id="$(id -u)" '$1 == u || $1 == id { f = 1 } END { exit !f }' "$1"
}

# True if pasta's AppArmor profile has PASTA_PODMAN_SIGNAL_RULE, at any indentation.
pasta_lets_podman_signal() {
  [[ -f "$PASTA_APPARMOR_PROFILE" ]] && awk -v rule="$PASTA_PODMAN_SIGNAL_RULE" \
    '{ sub(/^[ \t]+/, "") } $0 == rule { f = 1 } END { exit !f }' "$PASTA_APPARMOR_PROFILE"
}
