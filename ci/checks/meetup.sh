#!/bin/sh
# meetup Feature 门禁(仅当 LUBANCAT_FEATURES 含 meetup 时执行)。
# meetup-ota 已薄封装为调用 otactl，不再安装 meetup-ota-worker；
# meetup-display.service 仅挂 lubancat-mode-meetup.target（带 PartOf=），
# 由 multi-user.target.wants/lubancat-mode-meetup.target 作为开机默认模式。
set -eu

MANIFEST=${MANIFEST:-}
EXT4=${EXT4:-}
fail=0

if [ -n "$MANIFEST" ] && [ -f "$MANIFEST" ]; then
	if ! grep -qE '^meetup-demo[[:space:]]' "$MANIFEST"; then
		echo "::error::[meetup] manifest 缺 meetup-demo"
		fail=1
	fi
else
	echo "::error::[meetup] 缺少 MANIFEST"
	fail=1
fi

if [ -n "$EXT4" ] && [ -f "$EXT4" ]; then
	for p in \
		/usr/bin/meetup-display \
		/usr/local/bin/meetup-ota \
		/etc/meetup-ui.json \
		/etc/systemd/system/lubancat-mode-meetup.target.wants/meetup-display.service \
		/etc/systemd/system/multi-user.target.wants/lubancat-mode-meetup.target
	do
		if ! debugfs -R "stat $p" "$EXT4" 2>/dev/null | grep -q '^Inode:'; then
			echo "::error::[meetup] rootfs 缺 $p"
			fail=1
		fi
	done
	if debugfs -R "stat /usr/libexec/meetup-demo/meetup-ota-worker" "$EXT4" 2>/dev/null | grep -q '^Inode:'; then
		echo "::error::[meetup] rootfs 仍残留已退役的 meetup-ota-worker"
		fail=1
	fi
else
	echo "::error::[meetup] 缺少 EXT4"
	fail=1
fi

exit "$fail"
