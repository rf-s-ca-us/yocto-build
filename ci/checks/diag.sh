#!/bin/sh
# diag Feature 门禁(仅当 LUBANCAT_FEATURES 含 diag 时执行)。
set -eu

MANIFEST=${MANIFEST:-}
EXT4=${EXT4:-}
fail=0

if [ -n "$MANIFEST" ] && [ -f "$MANIFEST" ]; then
	if ! grep -qE '^diag-device-service[[:space:]]' "$MANIFEST"; then
		echo "::error::[diag] manifest 缺 diag-device-service"
		fail=1
	fi
else
	echo "::error::[diag] 缺少 MANIFEST"
	fail=1
fi

if [ -n "$EXT4" ] && [ -f "$EXT4" ]; then
	for p in \
		/usr/sbin/diagd \
		/usr/bin/diagctl \
		/etc/diag-device/config.json \
		/etc/systemd/system/diagd.service.d/10-persistent.conf \
		/etc/systemd/system/otad.service.d/10-onfailure-diag.conf \
		/etc/systemd/system/vps1-reverse-ssh.service.d/10-onfailure-diag.conf \
		/etc/systemd/system/mihomo.service.d/10-onfailure-diag.conf \
		/etc/systemd/system/hermes-gateway.service.d/10-onfailure-diag.conf
	do
		if ! debugfs -R "stat $p" "$EXT4" 2>/dev/null | grep -q '^Inode:'; then
			echo "::error::[diag] rootfs 缺 $p"
			fail=1
		fi
	done
	for u in diagd.service diag-capture@.service diag-periodic.service diag-periodic.timer; do
		found=0
		for base in /lib/systemd/system /usr/lib/systemd/system /etc/systemd/system; do
			if debugfs -R "stat $base/$u" "$EXT4" 2>/dev/null | grep -q '^Inode:'; then
				found=1
				break
			fi
		done
		if [ "$found" -ne 1 ]; then
			echo "::error::[diag] rootfs 缺 unit $u"
			fail=1
		fi
	done
	# 严禁触碰 rk3566-gimbal
	for g in /etc/systemd/system/rk3566-gimbal.service.d/10-onfailure-diag.conf /etc/systemd/system/rk3566-gimbal.d/10-onfailure-diag.conf; do
		if debugfs -R "stat $g" "$EXT4" 2>/dev/null | grep -q '^Inode:'; then
			echo "::error::[diag] 禁止给 rk3566-gimbal 挂载 OnFailure=: $g"
			fail=1
		fi
	done
else
	echo "::error::[diag] 缺少 EXT4"
	fail=1
fi

exit "$fail"
