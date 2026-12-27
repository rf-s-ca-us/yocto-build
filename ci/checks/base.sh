#!/bin/sh
# 底座必跑门禁:校验 rootfs.manifest 底座包、keyring、rootfs 核心文件、
# 底座 DTB 节点(GMAC1/USB-A 5V VBUS/Wi-Fi 供电)以及内核 container.cfg + ota.cfg。
#
# 用法:
#   MANIFEST=... EXT4=... DTS=... OTA_VERSION=... ci/checks/base.sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
BSP_DIR=$("$ROOT/ci/bsp-dir.sh")
MANIFEST=${MANIFEST:-}
EXT4=${EXT4:-}
DTS=${DTS:-}
KEYRING=${KEYRING:-$BSP_DIR/recipes-core/rauc-conf/files/keyring.pem}
fail=0

if [ -n "$MANIFEST" ] && [ -f "$MANIFEST" ]; then
	grep -qE '^(crun|runc)' "$MANIFEST" \
		|| echo "::warning::manifest 里没有 crun/runc —— podman 缺 OCI runtime,容器起不来"
	for pkg in podman rauc lubancat-rauc-conf ota-device-service lubancat-ota-config lubancat-persistent lubancat-journald-conf lubancat-containers-conf lubancat-quadlet-modes lubancat-netcfg lubancat-wifi lubancat-ssh-authkeys; do
		if ! grep -qE "^${pkg}[[:space:]]" "$MANIFEST"; then
			echo "::error::[base] manifest 缺底座包 $pkg"
			fail=1
		fi
	done
else
	echo "::error::[base] 缺少 MANIFEST: ${MANIFEST:-<空>}"
	fail=1
fi

if [ -n "$EXT4" ] && [ -f "$EXT4" ]; then
	"$ROOT/ci/check-image-rauc-keyring.sh" "$EXT4" "$KEYRING" || fail=1
	"$ROOT/ci/check-image-rootfs.sh" "$EXT4" || fail=1
else
	echo "::error::[base] 缺少 EXT4: ${EXT4:-<空>}"
	fail=1
fi

if [ -n "$DTS" ] && [ -f "$DTS" ]; then
	node() {
		awk -v n="$1" '$0 ~ "^\t"n" \\{" {f=1} f {print} f && /^\t};/ {exit}' "$DTS"
	}
	if node vcc5v0-host-regulator | grep -qE '^\s+pinctrl-0 = '; then
		echo "::error::[base] vcc5v0-host-regulator 还占着 pinctrl-0(GPIO0_A6) —— 网口会消失"
		fail=1
	fi
	if ! node vcc5v0-host-regulator | grep -qE 'gpio = <0x[0-9a-f]+ 0x0?1 0x0?0>'; then
		echo "::error::[base] vcc5v0-host-regulator 的 gpio 不是 <gpio3 RK_PA1 ACTIVE_HIGH>"
		fail=1
	fi
	if node rk809-sound | grep -qE '^\s+(hp-det-gpio|pinctrl-0) = '; then
		echo "::error::[base] rk809-sound 还占着 hp-det-gpio/pinctrl-0(GPIO3_A1)"
		fail=1
	fi
	if ! node vcc5v0-usb30-host-regulator | grep -qE 'gpio = <0x[0-9a-f]+ 0x13 0x0?0>'; then
		echo "::error::[base] vcc5v0-usb30-host-regulator 的 gpio 不是 <gpio4 RK_PC3 ACTIVE_HIGH>"
		fail=1
	fi
	if ! node vcc3v3-wlan-regulator | grep -q '0x1d 0x01'; then
		echo "::error::[base] vcc3v3-wlan-regulator 的 gpio 不是 <gpio0 29 ACTIVE_LOW>"
		fail=1
	fi
fi

if [ "${SKIP_KERNEL_CONFIG:-0}" != "1" ]; then
	LUBANCAT_HW_DISPLAY="${LUBANCAT_HW_DISPLAY:-headless}" "$ROOT/ci/check-kernel-config.sh" || fail=1
fi

exit "$fail"
