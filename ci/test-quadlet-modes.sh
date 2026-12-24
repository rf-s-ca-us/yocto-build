#!/bin/sh
# 验证 lubancat-mode 脚本的 BusyBox 兼容性、参数校验与互斥切换行为。
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SCRIPT=$ROOT/meta-lubancat-base/recipes-containers/lubancat-quadlet-modes/files/lubancat-mode
TARGET_DIR=$ROOT/meta-lubancat-base/recipes-containers/lubancat-quadlet-modes/files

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

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
log="$tmp/calls.log"
cat > "$tmp/systemctl" <<EOF
#!/bin/sh
echo "\$*" >> "$log"
if [ "\$1" = "is-active" ]; then
	if [ "\$2" = "lubancat-mode-vision.target" ]; then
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
