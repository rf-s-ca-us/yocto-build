#!/bin/sh
# 验证 lubancat-mode 脚本的 BusyBox 兼容性、参数校验、互斥目标、
# meetup-display.service 的 PartOf= 约束以及 lubancat-workload.slice。
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SCRIPT=$ROOT/meta-base/recipes-containers/lubancat-quadlet-modes/files/lubancat-mode
TARGET_DIR=$ROOT/meta-base/recipes-containers/lubancat-quadlet-modes/files
MEETUP_SVC=$ROOT/meta-features/recipes-demo/meetup-demo/files/meetup-display.service
SLICE_FILE=$TARGET_DIR/lubancat-workload.slice

fail=0
echo "== lubancat-mode 语法与互斥目标"
sh -n "$SCRIPT" && echo "  ok   sh -n lubancat-mode" || fail=1
if sed 's/#.*//' "$SCRIPT" | grep -q 'isolate'; then
	echo "  FAIL lubancat-mode 禁止调用 systemctl isolate (会误停 sshd/networkd)"
	fail=1
else
	echo "  ok   未调用 systemctl isolate"
fi

for t in base vision meetup; do
	tf="$TARGET_DIR/lubancat-mode-$t.target"
	[ -f "$tf" ] && grep -q '^Conflicts=' "$tf" \
		&& echo "  ok   lubancat-mode-$t.target 声明 Conflicts=" \
		|| { echo "  FAIL $tf 缺少 Conflicts="; fail=1; }
done

echo "== workload slice 与 meetup-display PartOf= 语义"
[ -f "$SLICE_FILE" ] && grep -q '^MemoryHigh=' "$SLICE_FILE" && grep -q '^MemoryMax=' "$SLICE_FILE" \
	&& echo "  ok   lubancat-workload.slice 声明 MemoryHigh/MemoryMax" \
	|| { echo "  FAIL $SLICE_FILE 缺失或未设内存上限"; fail=1; }

grep -q '^PartOf=lubancat-mode-meetup\.target$' "$MEETUP_SVC" \
	&& grep -q '^Conflicts=.*lubancat-mode-base\.target' "$MEETUP_SVC" \
	&& grep -q '^WantedBy=lubancat-mode-meetup\.target$' "$MEETUP_SVC" \
	&& ! grep -q 'multi-user\.target' "$MEETUP_SVC" \
	&& echo "  ok   meetup-display.service 仅挂 meetup.target 且声明 PartOf=/Conflicts=" \
	|| { echo "  FAIL meetup-display.service 生命周期声明不对"; fail=1; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
log="$tmp/calls.log"
cat > "$tmp/systemctl" <<EOF
#!/bin/sh
echo "\$*" >> "$log"
if [ "\$1" = "is-active" ]; then
	if [ "\$2" = "lubancat-mode-vision.target" ] || [ "\$2" = "vision-station.service" ]; then
		echo active
	else
		echo inactive
	fi
fi
EOF
chmod +x "$tmp/systemctl"

echo "== lubancat-mode 行为 mock"
out=$(LUBANCAT_SYSTEMCTL="$tmp/systemctl" "$SCRIPT" list | tr '\n' ' ')
[ "$out" = "base vision meetup " ] \
	&& echo "  ok   list 输出 base vision meetup" \
	|| { echo "  FAIL list 输出不对: [$out]"; fail=1; }

status_out=$(LUBANCAT_SYSTEMCTL="$tmp/systemctl" "$SCRIPT" status)
printf '%s\n' "$status_out" | grep -q 'vision-station\.service' \
	&& printf '%s\n' "$status_out" | grep -q 'meetup-display\.service' \
	&& echo "  ok   status 展示挂靠业务服务状态" \
	|| { echo "  FAIL status 未展示业务服务状态:\n$status_out"; fail=1; }

: > "$log"
LUBANCAT_SYSTEMCTL="$tmp/systemctl" "$SCRIPT" switch vision
grep -qx 'stop lubancat-mode-base.target' "$log" \
	&& grep -qx 'stop lubancat-mode-meetup.target' "$log" \
	&& grep -qx 'start lubancat-mode-vision.target' "$log" \
	&& echo "  ok   switch vision 先停互斥模式再启动 vision" \
	|| { echo "  FAIL switch vision 调用序列不对:"; cat "$log"; fail=1; }

if LUBANCAT_SYSTEMCTL="$tmp/systemctl" "$SCRIPT" switch bogus >/dev/null 2>&1; then
	echo "  FAIL 非法模式 bogus 应返回非零"
	fail=1
else
	echo "  ok   非法模式返回非零"
fi

exit "$fail"
