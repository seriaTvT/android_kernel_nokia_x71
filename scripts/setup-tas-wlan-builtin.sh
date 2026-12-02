#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0
set -euo pipefail

cd "$(dirname "$0")/.."
patch="$PWD/scripts/patches/tas-wlan-builtin.patch"
wlan=drivers/staging/qcacld-3.0

bash scripts/fetch-tas-wlan.sh drivers/staging
if ! git -C "$wlan" apply --reverse --check "$patch" 2>/dev/null; then
    git -C "$wlan" apply "$patch"
fi
