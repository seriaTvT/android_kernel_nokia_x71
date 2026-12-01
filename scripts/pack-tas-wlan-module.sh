#!/usr/bin/env bash
set -euo pipefail

module=$(realpath "${1:?Usage: pack-tas-wlan-module.sh WLAN_KO KERNEL_NOTES OUTPUT_ZIP}")
notes=$(realpath "${2:?Missing kernel .notes file}")
output=$(realpath -m "${3:?Missing output ZIP}")
test -s "$module" && test -s "$notes"

stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
install -m 0644 "$module" "$stage/qca_cld3_wlan.ko"
install -m 0644 "$notes" "$stage/kernel.notes"
touch "$stage/skip_mount"

cat > "$stage/module.prop" <<'EOF'
id=tas_droidspaces_wlan
name=Nokia X71 Droidspaces WLAN
version=5.1.1.65W
versionCode=1
author=Qualcomm and Nokia X71 kernel contributors
description=Loads the signed WLAN driver for its matching Nokia X71 Droidspaces kernel.
EOF

cat > "$stage/post-fs-data.sh" <<'EOF'
#!/system/bin/sh
module_dir=${0%/*}
if ! cmp -s "$module_dir/kernel.notes" /sys/kernel/notes; then
    log -t tas-wlan 'Kernel build differs from the WLAN package'
    exit 0
fi
if grep -q '^wlan ' /proc/modules; then
    exit 0
fi
if output=$(insmod "$module_dir/qca_cld3_wlan.ko" 2>&1); then
    log -t tas-wlan 'Loaded paired WLAN module'
else
    log -t tas-wlan "WLAN module load failed: $output"
fi
EOF
chmod 0755 "$stage/post-fs-data.sh"

(
    cd "$stage"
    zip -q -X wlan.zip module.prop post-fs-data.sh skip_mount kernel.notes qca_cld3_wlan.ko
)
install -m 0644 "$stage/wlan.zip" "$output"
