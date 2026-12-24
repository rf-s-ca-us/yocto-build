#!/bin/sh
# 7 寸 MIPI 屏硬件门禁(仅当 LUBANCAT_HW_DISPLAY=mipi7 时执行)。
set -eu

DTS=${DTS:-}
if [ -z "$DTS" ] || [ ! -f "$DTS" ]; then
	echo "::error::[mipi7] 缺少 DTS"
	exit 1
fi

node() {
	awk -v n="$1" '$0 ~ "^\t"n" \\{" {f=1} f {print} f && /^\t};/ {exit}' "$DTS"
}
subnode() {
	awk -v n="$1" '$0 ~ "^\t\t"n" \\{" {f=1} f {print} f && /^\t\t};/ {exit}'
}
has_prop() {
	awk -v p="$1" '$0 == "\t\t" p {found=1} END {exit !found}'
}

fail=0
if ! node dsi@fe070000 | has_prop 'status = "okay";'; then
	echo "::error::[mipi7] dsi@fe070000 未启用"
	fail=1
fi
if ! node dsi@fe070000 | grep -qE 'hactive = <0x0*400>;' || \
   ! node dsi@fe070000 | grep -qE 'vactive = <0x0*258>;'; then
	echo "::error::[mipi7] dsi@fe070000 时序不是 1024x600"
	fail=1
fi
if ! node dsi@fe060000 | has_prop 'status = "disabled";'; then
	echo "::error::[mipi7] dsi@fe060000 未关闭"
	fail=1
fi
if ! node hdmi@fe0a0000 | has_prop 'status = "disabled";'; then
	echo "::error::[mipi7] hdmi@fe0a0000 未关闭"
	fail=1
fi
if ! node mipi-dsi1-power-regulator | grep -qE 'gpio = <0x[0-9a-f]+ 0x1d 0x0?0>;'; then
	echo "::error::[mipi7] mipi-dsi1-power-regulator 的 gpio 不是 <gpio3 RK_PD5 ACTIVE_HIGH>"
	fail=1
fi
if ! node i2c@fe5e0000 | subnode gt911@5d | grep -q '"goodix,gt911"'; then
	echo "::error::[mipi7] i2c@fe5e0000 下缺少 goodix,gt911@5d"
	fail=1
fi
if node i2c@fe5e0000 | subnode mxc6655xa@15 | grep -q 'status = "okay";'; then
	echo "::error::[mipi7] i2c@fe5e0000 下的 mxc6655xa@15 仍为 okay"
	fail=1
fi

exit "$fail"
