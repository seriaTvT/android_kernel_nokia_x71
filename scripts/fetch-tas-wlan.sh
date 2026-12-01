#!/usr/bin/env bash
set -euo pipefail

destination=${1:?Usage: fetch-tas-wlan.sh DESTINATION}
mkdir -p "$destination"

fetch_component() {
    local component=$1 revision=$2
    local repository="$destination/$component"
    local url="https://github.com/CodeLinaro-mirror/la_platform_vendor_qcom-opensource_wlan_${component}.git"

    git init -q "$repository"
    git -C "$repository" fetch --depth 1 --no-tags "$url" "$revision"
    git -C "$repository" checkout -q --detach FETCH_HEAD
    test "$(git -C "$repository" rev-parse HEAD)" = "$revision"
}

# The 00CN_1_18J vendor module identifies itself as 5.1.1.65W.
fetch_component qcacld-3.0 127e8cb0b3a5fb4936e71ef8b3bcdcffa74b36c6
fetch_component qca-wifi-host-cmn 9c6c55b75a75bcc824cd7185f1e34852d3a0712b
fetch_component fw-api 0598d53502cf6abd1d4f8b4ea22f5da0ce30b32d
