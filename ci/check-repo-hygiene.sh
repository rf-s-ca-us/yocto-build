#!/bin/sh
# 仓内源码卫生门禁(验收项 5.6):
# 断言 yocto-rk3566 内不存在:
#   1. vision-station/ 目录
#   2. hermes-* 或 mihomo 配方(已独立拆至 meta-hermes)
#   3. 旧的单体 meta-lubancat/ 目录
#   4. 超过 200 行的自研业务应用或驱动源码(.c/.h/.py,排除 ci/ 测试脚本)
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

fail=0

echo "== check-repo-hygiene"
if git ls-files 'vision-station/*' | grep -q .; then
	echo "  FAIL yocto-rk3566 仍包含 vision-station/ 目录"
	fail=1
else
	echo "  ok   无 vision-station/ 目录"
fi

if git ls-files 'meta-lubancat/*' | grep -q .; then
	echo "  FAIL 仍残留旧单体 meta-lubancat/ 目录"
	fail=1
else
	echo "  ok   已移除旧单体 meta-lubancat/ 目录"
fi

bad_recipes=$(git ls-files | grep -E '(^|/)(hermes-[^/]+|mihomo)[^/]*\.bb$' || true)
if [ -n "$bad_recipes" ]; then
	echo "  FAIL 仍包含应外置到 meta-hermes 的配方:"
	printf '%s\n' "$bad_recipes" | sed 's/^/       | /'
	fail=1
else
	echo "  ok   无 hermes-* / mihomo 配方"
fi

bad_src=0
for f in $(git ls-files '*.c' '*.h' '*.py' | grep -v '^ci/' | grep -v '^docs/' || true); do
	[ -f "$f" ] || continue
	n=$(wc -l < "$f")
	if [ "$n" -gt 200 ]; then
		echo "  FAIL 源码文件超过 200 行 ($n): $f"
		bad_src=1
		fail=1
	fi
done
if [ "$bad_src" -eq 0 ]; then
	echo "  ok   无超过 200 行的自研业务/驱动源码文件"
fi

exit "$fail"
