#!/bin/sh
# 验证 ci/checks/run.sh 动态门禁在 base / daily / meetup 三种组合下的正反用例。
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BSP_DIR=$("$ROOT/ci/bsp-dir.sh")
RUN=$ROOT/ci/checks/run.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fail=0
expect() {
	name=$1
	want=$2
	shift 2
	set +e
	"$@" >"$tmp/out" 2>&1
	got=$?
	set -e
	if [ "$got" -eq "$want" ]; then
		printf '  ok   %s\n' "$name"
	else
		printf '  FAIL %s (exit %s, want %s)\n' "$name" "$got" "$want"
		sed 's/^/       | /' "$tmp/out"
		fail=1
	fi
}

make_fixture() {
	name=$1
	mode=$2
	dir="$tmp/$name"
	rm -rf "$dir"
	mkdir -p \
		"$dir/root/etc/rauc" \
		"$dir/root/etc/ota-device" \
		"$dir/root/etc/systemd/journald.conf.d" \
		"$dir/root/etc/systemd/system/rauc.service.d" \
		"$dir/root/etc/systemd/system/otad.service.d" \
		"$dir/root/etc/systemd/system/systemd-journal-flush.service.d" \
		"$dir/root/etc/systemd/system/default.target.wants" \
		"$dir/root/etc/systemd/system/multi-user.target.wants" \
		"$dir/root/etc/systemd/system/lubancat-mode-meetup.target.wants" \
		"$dir/root/lib/systemd/system/podman-restart.service.d" \
		"$dir/root/usr/libexec/lubancat-persistent" \
		"$dir/root/usr/sbin" \
		"$dir/root/usr/bin" \
		"$dir/root/usr/local/bin"
	cp "$BSP_DIR/recipes-core/rauc-conf/files/system.conf" "$dir/root/etc/rauc/system.conf"
	cp "$BSP_DIR/recipes-core/rauc-conf/files/keyring.pem" "$dir/root/etc/rauc/keyring.pem"
	chmod 0644 "$dir/root/etc/rauc/system.conf" "$dir/root/etc/rauc/keyring.pem"
	cp "$BSP_DIR/recipes-core/rauc-conf/files/10-lubancat-data.conf" "$dir/root/etc/systemd/system/rauc.service.d/10-lubancat-data.conf"
	cp "$ROOT/meta-base/recipes-core/ota/files/10-persistent.conf" "$dir/root/etc/systemd/system/otad.service.d/10-persistent.conf"
	cp "$ROOT/meta-base/recipes-core/journald/files/50-lubancat.conf" "$dir/root/etc/systemd/journald.conf.d/50-lubancat.conf"
	cp "$ROOT/meta-base/recipes-core/journald/files/10-persistent.conf" "$dir/root/etc/systemd/system/systemd-journal-flush.service.d/10-persistent.conf"
	printf '{}\n' > "$dir/root/etc/ota-device/config.json"
	printf '123-deadbeef\n' > "$dir/root/etc/ota-version"
	ln -s /dev/null "$dir/root/etc/systemd/system/rauc-mark-good.service"
	ln -s /dev/null "$dir/root/etc/systemd/system/busybox-syslog.service"
	ln -s /dev/null "$dir/root/etc/systemd/system/busybox-klogd.service"
	printf 'LABEL=data /var/lib/containers ext4 defaults,nofail,x-systemd.wants=lubancat-format-data.service 0 2\n' > "$dir/root/etc/fstab"
	for f in \
		usr/sbin/otad \
		usr/bin/otactl \
		usr/libexec/lubancat-persistent/format-data-if-empty \
		usr/libexec/lubancat-persistent/mount-persistent \
		usr/libexec/lubancat-persistent/rauc-slot-hook \
		usr/libexec/lubancat-persistent/seal-data-store \
		usr/local/bin/lubancat-mode \
		lib/systemd/system/otad.service \
		lib/systemd/system/lubancat-format-data.service \
		lib/systemd/system/lubancat-data-seal.service \
		lib/systemd/system/lubancat-persistent.service \
		lib/systemd/system/lubancat-mode-base.target \
		lib/systemd/system/lubancat-mode-vision.target \
		lib/systemd/system/lubancat-mode-meetup.target \
		lib/systemd/system/lubancat-workload.slice \
		lib/systemd/system/podman-restart.service.d/10-lubancat.conf \
		etc/systemd/system/default.target.wants/podman-restart.service
	do
		: > "$dir/root/$f"
	done

	cat > "$dir/manifest" <<'EOF'
crun aarch64 1.0
podman aarch64 5.0
rauc aarch64 1.15
lubancat-rauc-conf aarch64 1.0
ota-device-service aarch64 0.1.0
lubancat-ota-config aarch64 1.0
lubancat-persistent aarch64 1.0
lubancat-journald-conf aarch64 1.0
lubancat-containers-conf aarch64 1.0
lubancat-quadlet-modes aarch64 1.0
lubancat-netcfg aarch64 1.0
lubancat-wifi aarch64 1.0
lubancat-ssh-authkeys aarch64 1.0
EOF

	cat > "$dir/base.dts" <<'EOF'
/ {
	vcc5v0-host-regulator {
		gpio = <0x1 0x01 0x00>;
	};
	rk809-sound {
		status = "okay";
	};
	vcc5v0-usb30-host-regulator {
		gpio = <0x2 0x13 0x00>;
	};
	vcc3v3-wlan-regulator {
		gpio = <0x3 0x1d 0x01>;
	};
EOF
	if [ "$mode" = "base" ]; then
		cat >> "$dir/base.dts" <<'EOF'
	hdmi@fe0a0000 {
		status = "disabled";
	};
	dsi@fe070000 {
		status = "disabled";
	};
	dsi@fe060000 {
		status = "disabled";
	};
};
EOF
	elif [ "$mode" = "daily" ]; then
		cat >> "$dir/manifest" <<'EOF'
hermes-agent aarch64 0.21
hermes-python aarch64 3.11
lubancat-nodejs aarch64 22.23
ripgrep aarch64 15.2
mihomo aarch64 1.19
ffmpeg aarch64 6.1
vscode-server aarch64 1.136
lubancat-reverse-ssh all 1.0
fluentbit aarch64 1.9.7
lubancat-fluentbit all 1.0
diag-device-service aarch64 0.1.0
kernel-module-gimbal-pwm-6.1.118 rk3566_lubancat 1.0
lubancat-gimbal-autoload rk3566_lubancat 1.0
EOF
		mkdir -p \
			"$dir/root/etc/lubancat-fluentbit" \
			"$dir/root/etc/systemd/system/td-agent-bit.service.d" \
			"$dir/root/etc/diag-device" \
			"$dir/root/etc/systemd/system/diagd.service.d" \
			"$dir/root/etc/systemd/system/otad.service.d" \
			"$dir/root/etc/systemd/system/vps1-reverse-ssh.service.d" \
			"$dir/root/etc/systemd/system/mihomo.service.d" \
			"$dir/root/etc/systemd/system/hermes-gateway.service.d"
		cp "$ROOT/meta-features/recipes-logging/lubancat-fluentbit/files/fluent-bit.conf" "$dir/root/etc/lubancat-fluentbit/fluent-bit.conf"
		cp "$ROOT/meta-features/recipes-logging/lubancat-fluentbit/files/10-lubancat.conf" "$dir/root/etc/systemd/system/td-agent-bit.service.d/10-lubancat.conf"
		: > "$dir/root/usr/sbin/diagd"
		: > "$dir/root/usr/bin/diagctl"
		: > "$dir/root/etc/diag-device/config.json"
		: > "$dir/root/lib/systemd/system/diagd.service"
		: > "$dir/root/lib/systemd/system/diag-capture@.service"
		: > "$dir/root/lib/systemd/system/diag-periodic.service"
		: > "$dir/root/lib/systemd/system/diag-periodic.timer"
		: > "$dir/root/etc/systemd/system/diagd.service.d/10-persistent.conf"
		for u in otad.service vps1-reverse-ssh.service mihomo.service hermes-gateway.service; do
			: > "$dir/root/etc/systemd/system/${u}.d/10-onfailure-diag.conf"
		done
		: > "$dir/root/etc/systemd/system/multi-user.target.wants/mihomo.service"
		: > "$dir/root/etc/systemd/system/multi-user.target.wants/hermes-gateway.service"
		: > "$dir/root/etc/systemd/system/multi-user.target.wants/vps1-reverse-ssh.service"
		cat >> "$dir/base.dts" <<'EOF'
	dsi@fe070000 {
		status = "okay";
		hactive = <0x400>;
		vactive = <0x258>;
	};
	dsi@fe060000 {
		status = "disabled";
	};
	hdmi@fe0a0000 {
		status = "disabled";
	};
	mipi-dsi1-power-regulator {
		gpio = <0x4 0x1d 0x00>;
	};
	i2c@fe5e0000 {
		gt911@5d {
			compatible = "goodix,gt911";
		};
		mxc6655xa@15 {
			status = "disabled";
		};
	};
	gimbal-pwm {
		status = "okay";
	};
};
EOF
	elif [ "$mode" = "meetup" ]; then
		cat >> "$dir/manifest" <<'EOF'
meetup-demo aarch64 1.0
EOF
		: > "$dir/root/usr/bin/meetup-display"
		: > "$dir/root/usr/local/bin/meetup-ota"
		: > "$dir/root/etc/meetup-ui.json"
		: > "$dir/root/etc/systemd/system/lubancat-mode-meetup.target.wants/meetup-display.service"
		: > "$dir/root/etc/systemd/system/multi-user.target.wants/lubancat-mode-meetup.target"
		cat >> "$dir/base.dts" <<'EOF'
	dsi@fe070000 {
		status = "okay";
		hactive = <0x400>;
		vactive = <0x258>;
	};
	dsi@fe060000 {
		status = "disabled";
	};
	hdmi@fe0a0000 {
		status = "disabled";
	};
	mipi-dsi1-power-regulator {
		gpio = <0x4 0x1d 0x00>;
	};
	i2c@fe5e0000 {
		gt911@5d {
			compatible = "goodix,gt911";
		};
	};
};
EOF
	elif [ "$mode" = "gui" ]; then
		cat >> "$dir/manifest" <<'EOF'
device-gui aarch64 0.1.0
device-gui-systemd aarch64 0.1.0
EOF
		mkdir -p "$dir/root/etc/device-gui"
		: > "$dir/root/usr/bin/device-gui"
		: > "$dir/root/etc/device-gui/config.json"
		: > "$dir/root/lib/systemd/system/device-gui.service"
		: > "$dir/root/etc/systemd/system/multi-user.target.wants/device-gui.service"
		cat >> "$dir/base.dts" <<'EOF'
	dsi@fe070000 {
		status = "okay";
		hactive = <0x400>;
		vactive = <0x258>;
	};
	dsi@fe060000 {
		status = "disabled";
	};
	hdmi@fe0a0000 {
		status = "disabled";
	};
	mipi-dsi1-power-regulator {
		gpio = <0x4 0x1d 0x00>;
	};
	i2c@fe5e0000 {
		gt911@5d {
			compatible = "goodix,gt911";
		};
	};
};
EOF
	elif [ "$mode" = "hdmi" ]; then
		cat >> "$dir/base.dts" <<'EOF'
	hdmi@fe0a0000 {
		status = "okay";
	};
	dsi@fe070000 {
		status = "disabled";
	};
	dsi@fe060000 {
		status = "disabled";
	};
};
EOF
	fi
	mke2fs -q -t ext4 -d "$dir/root" -b 4096 "$dir/rootfs.ext4" 4M >/dev/null 2>&1
}

echo "== dynamic checks"
make_fixture base base
expect "base profile 通过(无 hermes/meetup/gimbal)" 0 env \
	SKIP_KERNEL_CONFIG=1 OTA_VERSION=123-deadbeef \
	LUBANCAT_HW_DISPLAY=headless LUBANCAT_HW_GIMBAL=0 LUBANCAT_FEATURES="" \
	MANIFEST="$tmp/base/manifest" EXT4="$tmp/base/rootfs.ext4" DTS="$tmp/base/base.dts" "$RUN"

expect "base 镜像若强开 hermes 检查必须失败" 1 env \
	SKIP_KERNEL_CONFIG=1 OTA_VERSION=123-deadbeef \
	LUBANCAT_HW_DISPLAY=headless LUBANCAT_HW_GIMBAL=0 LUBANCAT_FEATURES="hermes" \
	MANIFEST="$tmp/base/manifest" EXT4="$tmp/base/rootfs.ext4" DTS="$tmp/base/base.dts" "$RUN"

make_fixture daily daily
expect "daily profile 通过(mipi7+hermes+devtools+tunnel+gimbal+logging+diag)" 0 env \
	SKIP_KERNEL_CONFIG=1 OTA_VERSION=123-deadbeef \
	LUBANCAT_HW_DISPLAY=mipi7 LUBANCAT_HW_GIMBAL=1 LUBANCAT_FEATURES="hermes devtools tunnel gimbal logging diag" \
	MANIFEST="$tmp/daily/manifest" EXT4="$tmp/daily/rootfs.ext4" DTS="$tmp/daily/base.dts" "$RUN"

make_fixture meetup meetup
expect "meetup profile 通过(mipi7+meetup, 无 hermes/反向屏蔽)" 0 env \
	SKIP_KERNEL_CONFIG=1 OTA_VERSION=123-deadbeef \
	LUBANCAT_HW_DISPLAY=mipi7 LUBANCAT_HW_GIMBAL=0 LUBANCAT_FEATURES="meetup" \
	MANIFEST="$tmp/meetup/manifest" EXT4="$tmp/meetup/rootfs.ext4" DTS="$tmp/meetup/base.dts" "$RUN"

make_fixture gui gui
expect "gui feature 通过(mipi7+gui)" 0 env \
	SKIP_KERNEL_CONFIG=1 OTA_VERSION=123-deadbeef \
	LUBANCAT_HW_DISPLAY=mipi7 LUBANCAT_HW_GIMBAL=0 LUBANCAT_FEATURES="gui" \
	MANIFEST="$tmp/gui/manifest" EXT4="$tmp/gui/rootfs.ext4" DTS="$tmp/gui/base.dts" "$RUN"

expect "base 镜像若强开 gui 检查必须失败" 1 env \
	SKIP_KERNEL_CONFIG=1 OTA_VERSION=123-deadbeef \
	LUBANCAT_HW_DISPLAY=headless LUBANCAT_HW_GIMBAL=0 LUBANCAT_FEATURES="gui" \
	MANIFEST="$tmp/base/manifest" EXT4="$tmp/base/rootfs.ext4" DTS="$tmp/base/base.dts" "$RUN"

make_fixture hdmi hdmi
expect "hdmi 硬件变体通过" 0 env \
	SKIP_KERNEL_CONFIG=1 OTA_VERSION=123-deadbeef \
	LUBANCAT_HW_DISPLAY=hdmi LUBANCAT_HW_GIMBAL=0 LUBANCAT_FEATURES="" \
	MANIFEST="$tmp/hdmi/manifest" EXT4="$tmp/hdmi/rootfs.ext4" DTS="$tmp/hdmi/base.dts" "$RUN"

expect "hdmi DTS 配 mipi7 检查必须失败" 1 env \
	SKIP_KERNEL_CONFIG=1 OTA_VERSION=123-deadbeef \
	LUBANCAT_HW_DISPLAY=mipi7 LUBANCAT_HW_GIMBAL=0 LUBANCAT_FEATURES="" \
	MANIFEST="$tmp/hdmi/manifest" EXT4="$tmp/hdmi/rootfs.ext4" DTS="$tmp/hdmi/base.dts" "$RUN"

exit "$fail"
