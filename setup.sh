#!/bin/sh
# 兼容薄封装:第三方 layer SHA 真源已迁至 kas/base.yml 与 kas/features/*.yml。
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROFILE=${1:-kas/profiles/daily.yml}

if ! command -v kas >/dev/null 2>&1; then
    echo "error: 未找到 kas。请先安装: python3 -m pip install kas" >&2
    echo "用法: ./setup.sh [kas/profiles/<base|daily|meetup>.yml]" >&2
    exit 1
fi

cd "$ROOT"
export KAS_WORK_DIR=${KAS_WORK_DIR:-$ROOT}
export KAS_BUILD_DIR=${KAS_BUILD_DIR:-$ROOT/build}
kas checkout "$PROFILE"
"$ROOT/ci/normalize-kas-bblayers.py" "$KAS_BUILD_DIR/conf/bblayers.conf" "$KAS_BUILD_DIR"
