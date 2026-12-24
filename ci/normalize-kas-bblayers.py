#!/usr/bin/env python3
"""规范化 kas 生成的 build/conf/bblayers.conf 中的 ${TOPDIR}/../ 路径。

背景（CI run 51542281347 实证）：
  kas 5.5 写入 bblayers.conf 时使用相对路径 ${TOPDIR}/../layers/poky/meta。
  BitBake 的 meta/conf/layer.conf 会用 os.path.normpath 规范化 COREBASE，
  而 recipe 的 THISDIR 保留 build/../layers/...。
  对于同时引用 SRC_URI=file://... (build/../...) 与 LIC_FILES_CHKSUM=file://${COREBASE}/...
  (layers/...) 的 recipe（如 systemd-systemctl-native、shadow-securetty），
  bitbake/lib/bb/siggen.py 按未规范化的原始路径字符串排序 file_checksum_values，
  导致 'b' < 'l' 翻转哈希拼接顺序，经 glibc -> gcc-runtime -> gcc-cross 级联击穿 sstate。

本脚本把 ${TOPDIR}/... 规范化为绝对规范路径，同时原样保留 BBPATH ?= "${TOPDIR}"。
"""

import os
import re
import sys


PATTERN = re.compile(r"\$\{TOPDIR\}/[^\s\"\\]+")


def normalize_bblayers(bblayers_path: str, topdir: str) -> str:
    abs_topdir = os.path.abspath(topdir)
    with open(bblayers_path, "r", encoding="utf-8") as fh:
        content = fh.read()

    def repl(match: re.Match[str]) -> str:
        raw = match.group(0).replace("${TOPDIR}", abs_topdir, 1)
        return os.path.normpath(raw)

    updated = PATTERN.sub(repl, content)
    if "/../" in updated or updated.endswith("/..") or ".." in [
        seg for line in updated.splitlines() for seg in re.split(r"[\s\"/]+", line)
    ]:
        raise SystemExit(
            f"error: 规范化后仍存在相对路径段 '..': {bblayers_path}"
        )

    with open(bblayers_path, "w", encoding="utf-8") as fh:
        fh.write(updated)
    return updated


def main() -> int:
    if len(sys.argv) != 3:
        sys.stderr.write("用法: normalize-kas-bblayers.py <bblayers.conf> <topdir>\n")
        return 2
    normalize_bblayers(sys.argv[1], sys.argv[2])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
