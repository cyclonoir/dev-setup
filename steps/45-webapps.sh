#!/usr/bin/env bash
# Step: dev-webapp, which makes a website a launcher app (a Vivaldi --app window, as Omarchy's web
# apps are), and on a work machine (--work) the Outlook web app. Outlook is added only while it's
# missing: after that it's yours to replace or remove with dev-webapp (a later --work run adds it back).

# shellcheck source=../lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

install_file "$FILES_DIR/bin/dev-webapp" "$WEBAPP_BIN" 0755

if [[ "$WORK_MACHINE" != 1 ]]; then
  ok "$MAIL_APP_NAME web app skipped: work machines only (--work)"
elif "$WEBAPP_BIN" list 2>/dev/null | grep -xF "$MAIL_APP_NAME" >/dev/null; then
  ok "web app exists: $MAIL_APP_NAME"
else
  run "$WEBAPP_BIN" add "$MAIL_APP_NAME" "$MAIL_APP_URL" "$MAIL_APP_ICON_URL"
fi
