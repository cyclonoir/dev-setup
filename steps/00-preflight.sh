#!/usr/bin/env bash

# shellcheck source=../lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

require_ubuntu

ok "setting up for user: $DEV_USER"

have curl || apt_install curl ca-certificates

if [[ "$WORK_MACHINE" == 1 ]]; then
  info "Checking IT compliance baseline (read-only; missing items are IT's part)"
  check_it_baseline
fi
