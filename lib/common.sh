#!/usr/bin/env bash
# shellcheck disable=SC2034  # constants are used by the scripts that source this file

set -euo pipefail

# Not overridable, since every per-user change goes to this account's $HOME.
DEV_USER="$(id -un)"
TERMINAL_PKG="foot"
UBUNTU_VERSION_ID="26.04"
UBUNTU_CODENAME="resolute"
GREETER_SESSION="Hyprland"
# nvim-treesitter needs a newer tree-sitter CLI than Ubuntu's.
# `podman compose` prefers docker-compose to podman-compose, which lacks `up --wait`.
MISE_TOOLS=(neovim@latest node@lts bun@latest go@latest dotnet@10 gh@latest claude@latest chezmoi@latest tree-sitter@latest dotnet:csharpier@latest uv@latest atuin@latest vivid@latest docker-compose@latest)
# gtk3 and gtk4 share one hook that fails unless both are rendered, so keep both or neither.
NOCTALIA_PALETTE="Everforest"
# Noctalia's shell text size, as a multiple of its default. The _WORK value applies with --work.
NOCTALIA_FONT_SCALE=1.0
NOCTALIA_FONT_SCALE_WORK=1.35
NOCTALIA_BUILTIN_TEMPLATES=(foot hyprland gtk3 gtk4 btop)
NOCTALIA_COMMUNITY_TEMPLATES=(tmux claude-code)
WALLPAPER_DIR="$HOME/Pictures/wallpapers/everforest"
WALLPAPER_ARCHIVE_URL="https://codeload.github.com/Apeiros-46B/everforest-walls/tar.gz/8f538b4e34a880748a471dc4c7aade6e29982417"
WALLPAPER_SKIP=(awesomewm)
WALLPAPER_INTERVAL_SECONDS=1800

# mise's .NET aborts without libicu78. Mason needs python3-venv for the venvs it puts Python tools in.
PKGS_BASE=(build-essential git git-lfs git-delta lazygit libicu78 python3-venv curl ca-certificates gpg jq unzip ripgrep fd-find tmux btop btm)
# atuin and vivid come from mise. Ubuntu's atuin uses `bind -k`, which fish 4 removed, and its vivid
# lacks the ansi theme.
PKGS_SHELL=(fish starship zoxide eza bat fzf 7zip)
PKGS_AD=(sssd-tools)
PKGS_HYPRLAND=(hyprland xdg-desktop-portal-hyprland wl-clipboard brightnessctl "$TERMINAL_PKG")
# polkit takes one agent per session, and this one would take the prompts from Noctalia's.
POLKIT_AGENT_REPLACED_PKG="hyprpolkitagent"
# Ubuntu packages hyprland-guiutils only from 26.10, so the hyprland step rebuilds that source package.
# The ~devsetup suffix sorts below the archive's own build, so a release upgrade replaces it.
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
# hyprland-preview-share-picker is Omarchy's screen-share picker, which previews each window and monitor.
# Ubuntu doesn't package it, so the share-picker step builds this release. The step installs the runtime
# packages before the build, so purging the build dependencies leaves them. The picker runs slurp to
# select a region.
SHARE_PICKER_REPO="https://github.com/WhySoBad/hyprland-preview-share-picker.git"
SHARE_PICKER_VERSION="0.3.1"
SHARE_PICKER_COMMIT="07602efe7a65dcef5399e22c162edf9fc331c46d"
SHARE_PICKER_BIN="$HOME/.local/bin/hyprland-preview-share-picker"
SHARE_PICKER_CONF_DIR="$HOME/.config/hyprland-preview-share-picker"
PKGS_SHARE_PICKER=(libgtk-4-1 libgtk4-layer-shell0 slurp)
SHARE_PICKER_BUILD_DEPS=(cargo pkgconf libgtk-4-dev libgtk4-layer-shell-dev)
PKGS_BROWSERS=(vivaldi-stable)
PKGS_WORK_BROWSERS=(microsoft-edge-stable)
PKGS_NOCTALIA=(noctalia)
PKGS_PODMAN=(podman podman-compose uidmap)
# pasta's AppArmor profile refuses signals from Podman, so removing a container's network fails and
# leaves the container behind (LP: #2154379). The podman step adds this rule until Ubuntu ships a fix.
PASTA_APPARMOR_PROFILE="/etc/apparmor.d/usr.bin.pasta"
PASTA_PODMAN_SIGNAL_RULE="signal (receive) peer=podman,"
CONTAINERS_DROPIN="$HOME/.config/containers/containers.conf.d/dev-setup.conf"
WINE_WPF_BIN="$HOME/.local/bin/wine-wpf"
WINE_DOTNET_BIN="$HOME/.local/bin/wine-dotnet"
WINE_WPF_DIR="$HOME/.local/share/wine-wpf"
WEBAPP_BIN="$HOME/.local/bin/dev-webapp"
MAIL_APP_NAME="Outlook"
# The keymap uses this URL, and Hyprland reads a # in it as a comment.
MAIL_APP_URL="https://outlook.office.com/mail/"
MAIL_APP_ICON_URL="https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/png/microsoft-outlook.png"
PKGS_VIRT=(qemu-system-x86 libvirt-daemon-system libvirt-clients virt-manager ovmf swtpm swtpm-tools cpu-checker)
PKGS_GREETD=(greetd noctalia-greeter)
PKGS_FPRINTD=(fprintd)
PKGS_FPRINTD_PAM=(libpam-fprintd)
FPRINT_PAM_LINE="auth    sufficient    pam_fprintd.so max-tries=2 timeout=10"
FPRINT_PAM_PATTERN='^[^#]*pam_fprintd\.so'
FPRINT_ENROLLED_PATTERN='^ +- #[0-9]+:'
# -? also matches PAM's "-auth" form.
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
FISH_DROPIN="$HOME/.config/fish/conf.d/dev-setup.fish"
LOGIN_SHELL="/usr/bin/fish"
DOTFILES_REPO_HTTPS="https://github.com/cyclonoir/dotfiles_chezmoi.git"
DOTFILES_REPO_SSH="git@personal.github.com:cyclonoir/dotfiles_chezmoi.git"
DOTFILES_SOURCE="$HOME/.local/share/chezmoi"
DEV_SETUP_REPO_HTTPS="https://github.com/cyclonoir/dev-setup.git"
DEV_SETUP_REPO_SSH="git@personal.github.com:cyclonoir/dev-setup.git"
KNOWN_HOSTS="$HOME/.ssh/known_hosts"
GITHUB_META_URL="https://api.github.com/meta"
AGE_KEY="$HOME/.config/chezmoi/key.txt"
HYPR_HELPERS=(dev-hypr-keybinds dev-hypr-pop dev-hypr-gaps dev-hypr-zoom dev-hypr-lid dev-hypr-terminal-cwd)
HYPR_WORK_HELPERS=(dev-hypr-meetings dev-hypr-boards)
LOGIND_POWER_KEY_CONF="/etc/systemd/logind.conf.d/10-dev-setup-power-key.conf"
HYPR_DIR="$HOME/.config/hypr"
HYPR_MANAGED_CONF="$HYPR_DIR/dev-setup.conf"
HYPR_WORK_CONF="$HYPR_DIR/dev-setup-work.conf"
XDPH_CONF="$HYPR_DIR/xdph.conf"
XDPH_SERVICE="xdg-desktop-portal-hyprland.service"
HYPR_BIND_PATTERN='^[[:space:]]*bind[a-z]*[[:space:]]*='
# Noctalia merges *.toml in name order with later files winning, so 00- lets the user's files override it.
NOCTALIA_MANAGED_CONF="$HOME/.config/noctalia/00-dev-setup.toml"
FOOT_CONF="$HOME/.config/foot/foot.ini"
# Not a .toml file, because Noctalia loads every *.toml in its config folder as config.
NOCTALIA_FOOT_TEMPLATE_DIR="/usr/share/noctalia/assets/templates/foot"
FOOT_LEGACY_TEMPLATE="$HOME/.config/noctalia/templates/foot-colors"
BOTTOM_TEMPLATE="$HOME/.config/noctalia/templates/bottom"
BTOP_CONF="$HOME/.config/btop/btop.conf"
THEME_HELPER="$HOME/.local/bin/dev-theme-sync"
NVIM_PLUGINS_DIR="$HOME/.config/nvim/lua/plugins"
NVIM_THEME_SPEC="$NVIM_PLUGINS_DIR/noctalia-theme.lua"
# noctalia-greeter points greetd.service at this file, so /etc/greetd/config.toml is never read.
GREETD_CONF="/etc/greetd/noctalia-greeter.toml"
GREETER_CONF="/var/lib/noctalia-greeter/greeter.toml"
GREETD_PAM="/etc/pam.d/greetd"
DISPLAY_MANAGER_LINK="/etc/systemd/system/display-manager.service"
DEFAULT_DM_FILE="/etc/X11/default-display-manager"
# A drop-in, so sssd.conf stays as the domain join wrote it.
SSSD_CONF="/etc/sssd/sssd.conf"
SSSD_KERBEROS_CONF="/etc/sssd/conf.d/10-dev-setup-kerberos.conf"
KRB5_KERBEROS_CONF="/etc/krb5.conf.d/dev-setup-kerberos.conf"

DEV_SETUP_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FILES_DIR="$DEV_SETUP_ROOT/files"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/dev-setup"
LOG_FILE="$STATE_DIR/install.log"
PALETTE_STATE_FILE="$STATE_DIR/palette"

DRY_RUN="${DRY_RUN:-0}"
SWITCH_DM="${SWITCH_DM:-0}"
WORK_MACHINE="${WORK_MACHINE:-0}"
RUN_ID="${RUN_ID:-$(date +%Y%m%d-%H%M%S)}"
USER_BACKUP_DIR="$STATE_DIR/backups/$RUN_ID"
SYSTEM_BACKUP_DIR="/var/backups/dev-setup/$RUN_ID"

# A dry run must not clobber the last real run's notices.
set_notices_file() {
  NOTICES_FILE="$STATE_DIR/notices"
  if [[ "$DRY_RUN" == 1 ]]; then NOTICES_FILE="$STATE_DIR/notices.dry-run"; fi
}
set_notices_file

# apt-get update counts as a change, so a step that reads CHANGED must not call apt_update unconditionally.
CHANGED=0

mkdir -p "$STATE_DIR"

# Steps must not set their own EXIT trap.
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

_log() {
  local level=$1
  shift
  printf '%s [%s] %s\n' "$(date '+%F %T')" "$level" "$*" >>"$LOG_FILE"
}
info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; _log INFO "$*"; }
ok()   { printf '\033[1;32m ok\033[0m %s\n' "$*"; _log OK "$*"; }
warn() { printf '\033[1;33m !!\033[0m %s\n' "$*" >&2; _log WARN "$*"; }
die()  { printf '\033[1;31merr\033[0m %s\n' "$*" >&2; _log ERROR "$*"; exit 1; }

# Logged too, because the next run replaces the notices file and greetd's rollback notice matters later.
notice() {
  touch "$NOTICES_FILE"
  grep -qxF -- "$*" "$NOTICES_FILE" && return 0
  printf '%s\n' "$*" >>"$NOTICES_FILE"
  _log NOTICE "$*"
}

is_dry_run() { [[ "$DRY_RUN" == 1 ]]; }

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

# Sets READ_PREFIX to `sudo -n` only if sudo is already unlocked, so dry runs never prompt for a password.
read_prefix() {
  READ_PREFIX=()
  if [[ "${1:-}" == sudo ]] && sudo -n true 2>/dev/null; then READ_PREFIX=(sudo -n); fi
}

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

# IT's baseline is only ever checked, never changed.
check_it_baseline() {
  check warn "Disk encrypted (LUKS)" bash -c 'lsblk -rno FSTYPE | grep -qx crypto_LUKS'
  check warn "Domain joined (realm list)" bash -c 'realm list --name-only | grep -q .'
  check warn "Sophos running (sophos-spl)" systemctl is-active --quiet sophos-spl
  check warn "Nessus Agent running (nessusagent)" systemctl is-active --quiet nessusagent
  check warn "FortiClient installed" pkg_installed forticlient
  check warn "GNOME installed (fallback session for IT and FortiClient)" pkg_installed gnome-shell
}

# What starts at boot. `systemctl is-enabled gdm3` can't tell, because gdm3 is an alias.
active_display_manager() {
  local target
  target=$(readlink -f "$DISPLAY_MANAGER_LINK" 2>/dev/null) || return 0
  [[ -e "$target" ]] && basename "$target"
  return 0
}

# No grep -q, because an early exit would SIGPIPE fc-list, which pipefail reports as "not found".
font_installed() { fc-list : family 2>/dev/null | grep -F "$1" >/dev/null; }

pkg_installed() { dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep 'install ok installed' >/dev/null; }

installed_pkgs() { dpkg-query -W -f='${db:Status-Status} ${Package}\n' | awk '$1 == "installed" { print $2 }' | LC_ALL=C sort; }

# Purges the build dependencies installed since $1, an installed_pkgs snapshot taken before them.
# Not every package added since the snapshot is a build dependency. Installing the build dependencies
# can upgrade an installed package, such as Mesa, to a version that needs new libraries, such as libllvm.
# Purging those libraries removes the upgraded package and every package that depends on it, the
# desktop included. So the function marks the added packages automatic and purges only the ones that
# autoremove would remove. It simulates the purge first, and skips it if the purge would remove any
# other package.
purge_pkgs_added_since() {
  local added removable unexpected
  mapfile -t added < <(LC_ALL=C comm -13 <(printf '%s\n' "$1") <(installed_pkgs))
  ((${#added[@]})) || return 0
  sudo_run apt-mark auto "${added[@]}" >/dev/null
  is_dry_run && return 0
  mapfile -t removable < <(LC_ALL=C comm -12 \
    <(printf '%s\n' "${added[@]}" | LC_ALL=C sort) \
    <(apt-get -s autoremove 2>/dev/null | awk '$1 == "Remv" { print $2 }' | sed 's/:.*//' | LC_ALL=C sort))
  ((${#removable[@]})) || return 0
  unexpected=$(apt-get -s purge "${removable[@]}" 2>/dev/null | awk '$1 == "Purg" || $1 == "Remv" { print $2 }' \
    | sed 's/:.*//' | LC_ALL=C sort | LC_ALL=C comm -23 - <(printf '%s\n' "${removable[@]}" | LC_ALL=C sort))
  if [[ -n "$unexpected" ]]; then
    warn "Left the build dependencies installed, because purging them would also remove these packages: $(tr '\n' ' ' <<<"$unexpected")"
    return 0
  fi
  info "removing the build dependencies: ${removable[*]}"
  sudo_run env DEBIAN_FRONTEND=noninteractive apt-get purge -y "${removable[@]}"
}

pkg_has_candidate() {
  local candidate
  candidate=$(apt-cache policy "$1" 2>/dev/null | awk '/Candidate:/ { print $2; exit }')
  [[ -n "$candidate" && "$candidate" != "(none)" ]]
}

apt_update() { sudo_run apt-get update; }

# Runs apt-get update first if a package has no install candidate, so steps that add a repo don't need to.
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

# Backups go outside the original's folder, because apt and PAM would read stray files in theirs.
# BACKED_UP covers dry runs, which copy nothing.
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

# Writes a dot-file beside the target and renames it over, because `install` alone writes in place
# and an interrupted run could leave /etc/pam.d/sudo empty and lock out sudo.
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

# Never pass the content as a $(...) that can fail. set -e doesn't catch a failed substitution in an
# argument, so the file would get whatever it printed.
install_content() {
  local tmp
  tmp=$(mktemp -p "$TMP_DIR")
  printf '%s\n' "$1" >"$tmp"
  install_file "$tmp" "${@:2}"
}

install_template() {
  local content kv
  content=$(<"$1")
  for kv in "${@:5}"; do
    # Quoted, or bash 5.2+ patsub_replacement would expand an unquoted & to the match.
    content=${content//"@${kv%%=*}@"/"${kv#*=}"}
  done
  install_content "$content" "$2" "$3" "$4"
}

# Appends with >>, because install_file would replace a symlinked dotfile with a plain file.
ensure_line() {
  local file=$1 line=$2
  if grep -qxsF -- "$line" "$file"; then
    ok "already in $file: $line"
    return 0
  fi
  backup_file "$file"
  CHANGED=$((CHANGED + 1))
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

# `noctalia config validate` exits 0 on unknown keys and invalid values, so check its warnings too.
noctalia_config_clean() {
  local out
  if ! out=$(noctalia config validate "$1" 2>&1) || grep -qE '^WARN|[1-9][0-9]* warning' <<<"$out"; then
    printf '%s\n' "$out" >&2
    return 1
  fi
}

# theme.lua can be a link to a file only Omarchy has, which -e alone misses.
omarchy_nvim_leftovers() {
  local f found=()
  for f in theme.lua omarchy-theme-hotreload.lua; do
    if [[ -e "$NVIM_PLUGINS_DIR/$f" || -L "$NVIM_PLUGINS_DIR/$f" ]]; then found+=("$f"); fi
  done
  ((${#found[@]})) && printf '%s\n' "${found[@]}"
}

tmux_conf_file() {
  if [[ -f "$HOME/.tmux.conf" ]]; then
    printf '%s\n' "$HOME/.tmux.conf"
  else
    printf '%s\n' "$HOME/.config/tmux/tmux.conf"
  fi
}

# The anchor and line go into sed, so they must not contain /, & or regex metacharacters.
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

# Not `id -nG`, which fails on an AD account when a group has no name. Group names there contain spaces too.
user_in_group() { getent group "$2" | cut -d: -f4 | tr ',' '\n' | grep -xF "$1" >/dev/null; }

is_local_account() { awk -F: -v u="$DEV_USER" '$1 == u { f = 1 } END { exit !f }' /etc/passwd; }

# getent, not /etc/passwd, because an AD account's shell comes from SSSD.
login_shell() { getent passwd "$DEV_USER" | cut -d: -f7; }

# These files may name the user or its numeric ID.
subid_has_range() {
  [[ -f "$1" ]] && awk -F: -v u="$DEV_USER" -v id="$(id -u)" '$1 == u || $1 == id { f = 1 } END { exit !f }' "$1"
}

pasta_lets_podman_signal() {
  [[ -f "$PASTA_APPARMOR_PROFILE" ]] && awk -v rule="$PASTA_PODMAN_SIGNAL_RULE" \
    '{ sub(/^[ \t]+/, "") } $0 == rule { f = 1 } END { exit !f }' "$PASTA_APPARMOR_PROFILE"
}
