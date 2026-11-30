#!/bin/sh
# SPDX-License-Identifier: GPL-2.0
set -eu

cd "$(dirname "$0")/.."
upstream=https://github.com/Baka-SU/BakaSU.git
if [ -d KernelSU ]; then
    if [ "$(git -C KernelSU remote get-url origin)" != "$upstream" ] ||
       [ -n "$(git -C KernelSU status --porcelain)" ]; then
        printf '%s\n' 'KernelSU must be a clean checkout of BakaSU.' >&2
        exit 1
    fi
    git -C KernelSU fetch origin refs/heads/main
    git -C KernelSU checkout --detach FETCH_HEAD
else
    git clone --branch main "$upstream" KernelSU
fi

if [ ! -L drivers/kernelsu ]; then
    ln -s ../KernelSU/kernel drivers/kernelsu
fi
if ! grep -Fxq 'source "drivers/kernelsu/Kconfig"' drivers/Kconfig; then
    sed -i '/^source "drivers\/haptics\/Kconfig"$/a\source "drivers/kernelsu/Kconfig"' drivers/Kconfig
fi
if ! grep -Fxq 'obj-$(CONFIG_KSU) += kernelsu/' drivers/Makefile; then
    printf '\nobj-$(CONFIG_KSU) += kernelsu/\n' >> drivers/Makefile
fi

git -C KernelSU rev-parse HEAD
