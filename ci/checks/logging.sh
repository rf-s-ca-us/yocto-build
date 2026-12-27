#!/bin/sh
# logging Feature 门禁(仅当 LUBANCAT_FEATURES 含 logging 时执行)。
set -eu

MANIFEST=${MANIFEST:-}
EXT4=${EXT4:-}
fail=0

if [ -n "$MANIFEST" ] && [ -f "$MANIFEST" ]; then
	for pkg in fluentbit lubancat-fluentbit; do
		if ! grep -qE "^${pkg}[[:space:]]" "$MANIFEST"; then
			echo "::error::[logging] manifest 缺 $pkg"
			fail=1
		fi
	done
else
	echo "::error::[logging] 缺少 MANIFEST"
	fail=1
fi

if [ -n "$EXT4" ] && [ -f "$EXT4" ]; then
	if debugfs -R "stat /etc/lubancat-fluentbit/fluent-bit.conf" "$EXT4" 2>/dev/null | grep -q '^Inode:'; then
		conf=$(debugfs -R "cat /etc/lubancat-fluentbit/fluent-bit.conf" "$EXT4" 2>/dev/null || true)
		if ! printf '%s\n' "$conf" | grep -q 'storage.total_limit_size.*64M'; then
			echo "::error::[logging] fluent-bit.conf 缺 storage.total_limit_size 64M"
			fail=1
		fi
		if ! printf '%s\n' "$conf" | grep -q 'Exclude.*rk3566-gimbal'; then
			echo "::error::[logging] fluent-bit.conf 未排除 rk3566-gimbal"
			fail=1
		fi
		if printf '%s\n' "$conf" | grep -qE '^[[:space:]]*Read_From_Tail[[:space:]]+On([[:space:]]|$)'; then
			echo "::error::[logging] fluent-bit.conf 禁止 Read_From_Tail On (Fluent Bit 1.9.7 + systemd 255 游标缺陷)"
			fail=1
		fi
	else
		echo "::error::[logging] rootfs 缺 /etc/lubancat-fluentbit/fluent-bit.conf"
		fail=1
	fi
	if ! debugfs -R "stat /etc/systemd/system/td-agent-bit.service.d/10-lubancat.conf" "$EXT4" 2>/dev/null | grep -q '^Inode:'; then
		echo "::error::[logging] rootfs 缺 /etc/systemd/system/td-agent-bit.service.d/10-lubancat.conf"
		fail=1
	fi
else
	echo "::error::[logging] 缺少 EXT4"
	fail=1
fi

exit "$fail"
