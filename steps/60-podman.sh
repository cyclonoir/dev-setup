#!/usr/bin/env bash

# shellcheck source=../lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

apt_install "${PKGS_PODMAN[@]}"

subid_range_size=65536

if subid_has_range /etc/subuid && subid_has_range /etc/subgid; then
  ok "subuid/subgid ranges exist for $DEV_USER"
else
  # AD users never went through useradd, so they have no range. usermod refuses to add one to a file
  # that doesn't exist, which is possible on an AD-only machine.
  for f in /etc/subuid /etc/subgid; do
    [[ -e "$f" ]] || sudo_run install -m 0644 /dev/null "$f"
  done
  first=$({ cat /etc/subuid /etc/subgid 2>/dev/null || true; } \
    | awk -F: 'BEGIN { m = 100000 } NF >= 3 { e = $2 + $3; if (e > m) m = e } END { print m }')
  last=$((first + subid_range_size - 1))
  args=()
  subid_has_range /etc/subuid || args+=(--add-subuids "$first-$last")
  subid_has_range /etc/subgid || args+=(--add-subgids "$first-$last")
  backup_file /etc/subuid sudo
  backup_file /etc/subgid sudo
  sudo_run usermod "${args[@]}" "$DEV_USER"
  ok "added subuid/subgid range $first-$last for $DEV_USER"
  run podman system migrate || warn "podman system migrate failed; it runs again on next login."
  notice "Log out and back in, then check rootless Podman: podman run --rm docker.io/library/hello-world"
fi

if [[ ! -f "$PASTA_APPARMOR_PROFILE" ]]; then
  ok "pasta isn't installed, so there's no AppArmor profile to fix"
elif pasta_lets_podman_signal; then
  ok "pasta's AppArmor profile lets Podman stop it"
else
  tmp=$(mktemp -p "$TMP_DIR")
  awk -v rule="$PASTA_PODMAN_SIGNAL_RULE" '
    { print; text = $0; sub(/^[ \t]+/, "", text) }
    text == "include <abstractions/pasta>" {
      indent = substr($0, 1, length($0) - length(text))
      print ""; print indent "# Allow podman to stop pasta (LP: #2154379)"; print indent rule
    }' "$PASTA_APPARMOR_PROFILE" >"$tmp"
  if cmp -s "$tmp" "$PASTA_APPARMOR_PROFILE"; then
    warn "No 'include <abstractions/pasta>' line in $PASTA_APPARMOR_PROFILE; add this rule by hand: $PASTA_PODMAN_SIGNAL_RULE"
  else
    install_file "$tmp" "$PASTA_APPARMOR_PROFILE" 0644 sudo
    if aa-enabled -q 2>/dev/null; then   # the container test has no AppArmor
      sudo_run apparmor_parser -r "$PASTA_APPARMOR_PROFILE"
    fi
  fi
fi

# docker-compose (a mise tool) reaches Podman through this socket.
if systemctl --user is-enabled -q podman.socket 2>/dev/null; then
  ok "podman.socket enabled"
elif systemctl --user show-environment >/dev/null 2>&1; then
  run systemctl --user enable --now podman.socket
else
  warn "No systemd user session to enable podman.socket in; in your desktop session run: systemctl --user enable --now podman.socket"
fi

install_content "[engine]
compose_warning_logs = false" "$CONTAINERS_DROPIN" 0644
