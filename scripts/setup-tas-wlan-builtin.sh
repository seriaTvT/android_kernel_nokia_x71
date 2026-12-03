#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0
set -euo pipefail

cd "$(dirname "$0")/.."
patch_dir="$PWD/scripts/patches"
wlan=drivers/staging/qcacld-3.0
wlan_common=drivers/staging/qca-wifi-host-cmn

bash scripts/fetch-tas-wlan.sh drivers/staging

apply_patch_once() {
    local repository=$1 patch=$2
    if ! git -C "$repository" apply --reverse --check "$patch" 2>/dev/null; then
        git -C "$repository" apply "$patch"
    fi
}

apply_patch_once "$wlan" "$patch_dir/tas-wlan-builtin.patch"
apply_patch_once "$wlan_common" "$patch_dir/tas-wlan-tso-skip-empty-fragments.patch"
