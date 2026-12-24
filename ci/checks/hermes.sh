#!/bin/sh
# hermes Feature 门禁(仅当 LUBANCAT_FEATURES 含 hermes 时执行)。
set -eu

MANIFEST=${MANIFEST:-}
EXT4=${EXT4:-}
fail=0

if [ -n "$MANIFEST" ] && [ -f "$MANIFEST" ]; then
	for pkg in hermes-agent hermes-python lubancat-nodejs ripgrep mihomo ffmpeg; do
		if ! grep -qE "^${pkg}[[:space:]]" "$MANIFEST"; then
			echo "::error::[hermes] manifest 缺 $pkg"
			fail=1
		fi
	done
else
	echo "::error::[hermes] 缺少 MANIFEST"
	fail=1
fi

if [ -n "$EXT4" ] && [ -f "$EXT4" ]; then
	for p in \
		/etc/systemd/system/multi-user.target.wants/mihomo.service \
		/etc/systemd/system/multi-user.target.wants/hermes-gateway.service
	do
		if ! debugfs -R "stat $p" "$EXT4" 2>/dev/null | grep -q '^Inode:'; then
			echo "::error::[hermes] rootfs 缺 $p"
			fail=1
		fi
	done
else
	echo "::error::[hermes] 缺少 EXT4"
	fail=1
fi

exit "$fail"
