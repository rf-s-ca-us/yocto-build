#!/bin/sh
# HDMI 显示硬件门禁(仅当 LUBANCAT_HW_DISPLAY=hdmi 时执行)。
set -eu

DTS=${DTS:-}
if [ -z "$DTS" ] || [ ! -f "$DTS" ]; then
	echo "::error::[hdmi] 缺少 DTS"
	exit 1
fi

node() {
	awk -v n="$1" '$0 ~ "^\t"n" \\{" {f=1} f {print} f && /^\t};/ {exit}' "$DTS"
}
has_prop() {
	awk -v p="$1" '$0 == "\t\t" p {found=1} END {exit !found}'
}

fail=0
if ! node hdmi@fe0a0000 | has_prop 'status = "okay";'; then
	echo "::error::[hdmi] hdmi@fe0a0000 未启用"
	fail=1
fi
if ! node dsi@fe070000 | has_prop 'status = "disabled";'; then
	echo "::error::[hdmi] dsi@fe070000 未关闭"
	fail=1
fi
if ! node dsi@fe060000 | has_prop 'status = "disabled";'; then
	echo "::error::[hdmi] dsi@fe060000 未关闭"
	fail=1
fi

exit "$fail"
