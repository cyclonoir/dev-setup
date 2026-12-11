#!/usr/bin/env bash
# SSSD gets a Kerberos ticket when you type your password, and the ticket expires after 10 hours.
# A fingerprint unlock doesn't reach SSSD, so without renewal the ticket expires during the day.
# AD renews a ticket only until its renew-until time.
# A manual kinit reads krb5.conf and not SSSD's config.
# Without renew_lifetime in krb5.conf, a kinit ticket stays renewable for 24 hours.

# shellcheck source=../lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

if is_local_account; then
  ok "local account, so there is no Kerberos ticket to renew"
  exit 0
fi

apt_install "${PKGS_AD[@]}"

# kinit reads krb5.conf each time it runs, so no service needs a restart.
before=$CHANGED
install_file "$FILES_DIR/krb5/dev-setup-kerberos.conf" "$KRB5_KERBEROS_CONF" 0644 sudo
if ((CHANGED > before)); then
  notice "Tickets from your next kinit stay renewable for up to 7 days."
fi

# The section header must match the domain name in sssd.conf exactly, so read it from there.
# realm list prints the name in capitals, which may not match.
read_prefix sudo
domain=$("${READ_PREFIX[@]}" sed -n 's/^domains[[:space:]]*=[[:space:]]*//p' "$SSSD_CONF" 2>/dev/null || true)
if [[ -z "$domain" ]]; then
  if is_dry_run; then
    info "sudo is locked, so the dry run can't read the domain from $SSSD_CONF"
    exit 0
  fi
  die "$SSSD_CONF has no domains line."
fi

# SSSD reads its config only when it starts. If it rejects the drop-in, AD sign-in fails at the next boot.
remove_and_die() {
  sudo_run rm -f "$SSSD_KERBEROS_CONF"
  sudo_run systemctl restart sssd
  die "$1 The step removed it and restarted SSSD without it."
}

before=$CHANGED
install_template "$FILES_DIR/sssd/10-dev-setup-kerberos.conf" "$SSSD_KERBEROS_CONF" 0640 sudo "DOMAIN=$domain"
if ((CHANGED > before)); then
  # SSSD runs as the sssd user, so its config files are root:sssd, like sssd.conf.
  sudo_run chgrp sssd "$SSSD_KERBEROS_CONF"
  sudo_run sssctl config-check || remove_and_die "sssctl config-check rejected $SSSD_KERBEROS_CONF."
  sudo_run systemctl restart sssd || remove_and_die "SSSD didn't start with $SSSD_KERBEROS_CONF."
  notice "SSSD now renews your Kerberos ticket every hour. Tickets from your next password sign-in stay renewable for up to 7 days."
fi
