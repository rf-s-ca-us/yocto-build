#!/bin/sh
# gui Feature 门禁(仅当 LUBANCAT_FEATURES 含 gui 时执行)。
set -eu

MANIFEST=${MANIFEST:-}
EXT4=${EXT4:-}
fail=0

if [ -n "$MANIFEST" ] && [ -f "$MANIFEST" ]; then
	if ! grep -qE '^device-gui[[:space:]]' "$MANIFEST"; then
		echo "::error::[gui] manifest 缺 device-gui"
		fail=1
	fi
	if ! grep -qE '^device-gui-systemd[[:space:]]' "$MANIFEST"; then
		echo "::error::[gui] manifest 缺 device-gui-systemd"
		fail=1
	fi
else
	echo "::error::[gui] 缺少 MANIFEST"
	fail=1
fi

if [ -n "$EXT4" ] && [ -f "$EXT4" ]; then
	for p in \
		/usr/bin/device-gui \
		/etc/device-gui/config.json \
		/etc/systemd/system/multi-user.target.wants/device-gui.service
	do
		if ! debugfs -R "stat $p" "$EXT4" 2>/dev/null | grep -q '^Inode:'; then
			echo "::error::[gui] rootfs 缺 $p"
			fail=1
		fi
	done
	found=0
	for base in /lib/systemd/system /usr/lib/systemd/system /etc/systemd/system; do
		if debugfs -R "stat $base/device-gui.service" "$EXT4" 2>/dev/null | grep -q '^Inode:'; then
			found=1
			break
		fi
	done
	if [ "$found" -ne 1 ]; then
		echo "::error::[gui] rootfs 缺 unit device-gui.service"
		fail=1
	fi
else
	echo "::error::[gui] 缺少 EXT4"
	fail=1
fi

exit "$fail"
