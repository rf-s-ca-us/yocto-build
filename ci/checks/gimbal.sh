#!/bin/sh
# gimbal Feature 门禁(仅当 LUBANCAT_FEATURES 含 gimbal 或 LUBANCAT_HW_GIMBAL=1 时执行)。
set -eu

MANIFEST=${MANIFEST:-}
DTS=${DTS:-}
fail=0

if [ -n "$MANIFEST" ] && [ -f "$MANIFEST" ]; then
	if ! grep -qE '^(kernel-module-gimbal-pwm(-[^[:space:]]+)?|gimbal-pwm)[[:space:]]' "$MANIFEST"; then
		echo "::error::[gimbal] manifest 缺 kernel-module-gimbal-pwm"
		fail=1
	fi
	if ! grep -qE '^lubancat-gimbal-autoload[[:space:]]' "$MANIFEST"; then
		echo "::error::[gimbal] manifest 缺 lubancat-gimbal-autoload"
		fail=1
	fi
else
	echo "::error::[gimbal] 缺少 MANIFEST"
	fail=1
fi

if [ -n "$DTS" ] && [ -f "$DTS" ]; then
	node() {
		awk -v n="$1" '$0 ~ "^\t"n" \\{" {f=1} f {print} f && /^\t};/ {exit}' "$DTS"
	}
	if ! node gimbal-pwm | grep -q 'status = "okay";'; then
		echo "::error::[gimbal] DTB 缺 gimbal-pwm status = \"okay\";"
		fail=1
	fi
	if ! node uart@fe6d0000 | grep -q 'status = "disabled";'; then
		# 兼容反编译节点名差异,仅当 uart9 地址节点存在时断言
		if grep -q '^\tuart@fe6d0000 {' "$DTS"; then
			echo "::error::[gimbal] uart9 未关闭"
			fail=1
		fi
	fi
fi

exit "$fail"
