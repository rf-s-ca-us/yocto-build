#!/bin/sh
# 无头硬件门禁(仅当 LUBANCAT_HW_DISPLAY=headless 时执行)。
set -eu

DTS=${DTS:-}
if [ -z "$DTS" ] || [ ! -f "$DTS" ]; then
	echo "::error::[headless] 缺少 DTS"
	exit 1
fi

node() {
	awk -v n="$1" '$0 ~ "^\t"n" \\{" {f=1} f {print} f && /^\t};/ {exit}' "$DTS"
}
has_prop() {
	awk -v p="$1" '$0 == "\t\t" p {found=1} END {exit !found}'
}

fail=0
for n in hdmi@fe0a0000 dsi@fe070000 dsi@fe060000; do
	if ! node "$n" | has_prop 'status = "disabled";'; then
		echo "::error::[headless] $n 未关闭"
		fail=1
	fi
done

exit "$fail"
