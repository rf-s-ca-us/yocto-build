#!/bin/sh
# 动态门禁调度入口:永远先跑 base.sh,再按 LUBANCAT_HW_DISPLAY / LUBANCAT_FEATURES
# 调度对应的硬件与功能子检查。
#
# 环境变量:
#   LUBANCAT_FEATURES      空格分隔: hermes devtools tunnel gimbal meetup logging diag gui
#   LUBANCAT_HW_DISPLAY    headless | hdmi | mipi7
#   LUBANCAT_HW_GIMBAL     0 | 1
#   MANIFEST / EXT4 / DTS  待检查产物路径
set -eu

CHECKS_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
FEATURES=${LUBANCAT_FEATURES:-}
HW_DISPLAY=${LUBANCAT_HW_DISPLAY:-headless}
HW_GIMBAL=${LUBANCAT_HW_GIMBAL:-0}

has_feature() {
	want=$1
	for f in $FEATURES; do
		if [ "$f" = "$want" ]; then
			return 0
		fi
	done
	return 1
}

fail=0
echo "== [check] base"
LUBANCAT_HW_DISPLAY="$HW_DISPLAY" "$CHECKS_DIR/base.sh" || fail=1

case "$HW_DISPLAY" in
mipi7 | hdmi | headless)
	echo "== [check] hw:$HW_DISPLAY"
	"$CHECKS_DIR/$HW_DISPLAY.sh" || fail=1
	;;
*)
	echo "::error::未知 LUBANCAT_HW_DISPLAY: $HW_DISPLAY"
	fail=1
	;;
esac

for feat in hermes devtools tunnel meetup logging diag gui; do
	if has_feature "$feat"; then
		echo "== [check] feature:$feat"
		"$CHECKS_DIR/$feat.sh" || fail=1
	fi
done

if has_feature gimbal || [ "$HW_GIMBAL" = "1" ]; then
	echo "== [check] feature:gimbal"
	"$CHECKS_DIR/gimbal.sh" || fail=1
fi

exit "$fail"
