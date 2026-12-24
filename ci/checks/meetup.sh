#!/bin/sh
# meetup Feature 门禁(仅当 LUBANCAT_FEATURES 含 meetup 时执行)。
# 注意:不再断言 /dev/null 屏蔽 lubancat-ota.timer 或 99-meetup-disable.conf。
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
		/usr/libexec/meetup-demo/meetup-ota-worker \
		/etc/meetup-ui.json \
		/etc/systemd/system/multi-user.target.wants/meetup-display.service
	do
		if ! debugfs -R "stat $p" "$EXT4" 2>/dev/null | grep -q '^Inode:'; then
			echo "::error::[meetup] rootfs 缺 $p"
			fail=1
		fi
	done
else
	echo "::error::[meetup] 缺少 EXT4"
	fail=1
fi

exit "$fail"
