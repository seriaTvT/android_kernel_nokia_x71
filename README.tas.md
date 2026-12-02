# Nokia X71 (TAS) kernel

This branch uses HMD's `Nokiax71_V1.18K` source release at
`ac23b1961d79ac1252acecaddad3d314c82cbfc8`. The `tas_stock_defconfig` target
reproduces the kernel configuration from the TAS stock Android 9 firmware.
The build workflow fetches BakaSU upstream `main` and records its commit
in `bakasu-revision.txt` alongside `Image.gz`.

## Build

For a BakaSU build, run `scripts/setup-tas-bakasu.sh` from the kernel tree.
It fetches upstream `main` with its Git history and connects it to Kbuild.
BakaSU uses the history to calculate the version reported to its Manager.

Set `CROSS_COMPILE` to the ARM64 GCC/binutils prefix, such as the kernel.org
GCC 5.5 `aarch64-linux-` prefix. Set `CROSS_COMPILE_ARM32` to the ARM32
Android GCC/binutils prefix and use an absolute path for `out`. The two
prefixes can include the absolute path to their respective tool directories.

```sh
out="$PWD/out"
mkdir -p "$out"
build_kernel() {
  make O="$out" ARCH=arm64 \
    CROSS_COMPILE="$CROSS_COMPILE" \
    CC="${CROSS_COMPILE}gcc" LD="${CROSS_COMPILE}ld" \
    CROSS_COMPILE_ARM32="$CROSS_COMPILE_ARM32" \
    CROSS_COMPILE_COMPAT="$CROSS_COMPILE_ARM32" \
    LDFLAGS_vmlinux='-p --no-undefined -X -pie -Bsymbolic --build-id --strip-debug' \
    "$@"
}
build_kernel tas_stock_defconfig
ARCH=arm64 scripts/kconfig/merge_config.sh -m -O "$out" \
  "$out/.config" arch/arm64/configs/tas_bakasu.config
build_kernel olddefconfig
build_kernel INSTALL_HDR_PATH="$out/usr" headers_install
build_kernel -j8 Image
```

Omit the BakaSU setup and fragment merge to build the stock configuration. When the host
uses OpenSSL 3 with separate headers and libraries, pass its header path in
`HOSTCFLAGS` and set `HOSTLOADLIBES_extract-cert` and
`HOSTLOADLIBES_sign-file` to the path of `libcrypto.so.3`. The tested
OpenSSL 3 build used host Clang with
`HOSTCFLAGS='-I/usr/include/openssl-3 -fcommon -Wno-error=implicit-function-declaration'`.
The target kernel continues to use ARM64 GCC.

## Droidspaces

The `tas/droidspaces` branch includes the two
[Droidspaces non-GKI kernel patches](https://github.com/ravindu644/Droidspaces-OSS/tree/77e63323c937ae69e260aa8432d6f664997312c1/Documentation/resources/kernel-patches/non-GKI).
The build workflow merges `tas_droidspaces.config` after `tas_bakasu.config`
on this branch and uploads the `nokia-x71-bakasu-droidspaces` artifact.
For a local build, use both fragments at the merge step above.

```sh
ARCH=arm64 scripts/kconfig/merge_config.sh -m -O "$out" "$out/.config" \
  arch/arm64/configs/tas_bakasu.config arch/arm64/configs/tas_droidspaces.config
```

The fragment enables the namespaces, resource controllers, devtmpfs,
OverlayFS, TUN, and virtual networking options available in this kernel.
It disables Android's legacy group-based socket restrictions so container UIDs
can use networking. Linux 4.4 still uses its legacy mount API and cgroups lack
namespace isolation.

The Android qtaguid driver supplies the iptables owner match and retains the
traffic accounting interfaces expected by the stock ROM. The upstream
qtaguid patch reports zero in the live-device columns of
`/proc/net/xt_qtaguid/iface_stat_fmt`.

The stock `qca_cld3_wlan.ko` on firmware 00CN_1_18J targets the original
kernel ABI. The workflow builds a matching 5.1.1.65W WLAN module and signs it
with a key trusted by the `Image.gz` from the same artifact. Install
`tas-droidspaces-wlan.zip` in BakaSU Manager and boot the kernel from that
same artifact. The module checks the kernel build ID before loading its
driver. When updating the kernel, install the matching ZIP as well.

For a manual temporary boot test, load the standalone driver from the same
artifact once Android starts.

```sh
adb push qca_cld3_wlan.ko /data/local/tmp/qca_cld3_wlan.ko
adb shell su -c 'insmod /data/local/tmp/qca_cld3_wlan.ko'
adb shell getprop gsm.version.baseband
adb shell su -c 'ip link show wlan0'
```

For container images with legacy cgroup support, `--force-cgroupv1` enables
Droidspaces to use the memory, CPU, and PID controllers on this kernel.
The experimental `tas/droidspaces-cgroup` branch also includes the cgroup
namespace backport. Its CI publishes `nokia-x71-bakasu-droidspaces-cgroup`
with its own matching WLAN ZIP.

The experimental `tas/droidspaces-wlan-builtin` branch links the same WLAN
driver into the kernel and registers it after ICNSS has probed. Its CI
publishes `nokia-x71-bakasu-droidspaces-wlan-builtin`. For a local build, run
`scripts/setup-tas-wlan-builtin.sh` before building and merge
`arch/arm64/configs/tas_wlan_builtin.config` after the Droidspaces fragment.
Disable the `tas_droidspaces_wlan` BakaSU module before temporarily booting
this image. Re-enable the module before returning to a module-based kernel.

Droidspaces 7.2.0 probes `/dev/net/tun`. Android on the X71 exposes its
TUN driver at `/dev/tun`. Apply
[`droidspaces-android-tun.patch`](scripts/patches/droidspaces-android-tun.patch)
to the Droidspaces 7.2.0 source at `77e63323c937` to recognize both paths.
The patch is for the Droidspaces backend.

## Pack a temporary boot image

Set `stock_boot` to the absolute path of the stock boot image for the
running TAS firmware. Run the following from an empty directory with
`magiskboot` available on `PATH`. The repack keeps the stock DTB, ramdisk,
and command line.

```sh
magiskboot unpack -n -h "$stock_boot"
gzip -n -9 < "$out/arch/arm64/boot/Image" > kernel
magiskboot repack -n "$stock_boot" tas-bakasu.img
magiskboot verify tas-bakasu.img
fastboot boot tas-bakasu.img
adb shell 'cat /proc/version; getprop sys.boot_completed'
adb logcat -b kernel -d | grep -iE 'KernelSU|BakaSU|adsp:'
```

The hooks follow the
[BakaSU manual integration guide](https://github.com/Baka-SU/Baka-SU.github.io/blob/main/docs/guide/manual-integrate.md).
