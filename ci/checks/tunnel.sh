#!/bin/sh
# tunnel Feature 门禁(仅当 LUBANCAT_FEATURES 含 tunnel 时执行)。
set -eu

MANIFEST=${MANIFEST:-}
EXT4=${EXT4:-}
fail=0

if [ -n "$MANIFEST" ] && [ -f "$MANIFEST" ]; then
	if ! grep -qE '^lubancat-reverse-ssh[[:space:]]' "$MANIFEST"; then
		echo "::error::[tunnel] manifest 缺 lubancat-reverse-ssh"
		fail=1
	fi
else
	echo "::error::[tunnel] 缺少 MANIFEST"
	fail=1
fi

if [ -n "$EXT4" ] && [ -f "$EXT4" ]; then
	if ! debugfs -R "stat /etc/systemd/system/multi-user.target.wants/vps1-reverse-ssh.service" "$EXT4" 2>/dev/null | grep -q '^Inode:'; then
		echo "::error::[tunnel] rootfs 缺 /etc/systemd/system/multi-user.target.wants/vps1-reverse-ssh.service"
		fail=1
	fi
else
	echo "::error::[tunnel] 缺少 EXT4"
	fail=1
fi

exit "$fail"
