#!/bin/sh
# Resolve path to the standalone meta-lubancat-bsp checkout.
# Usage (sourced or executed):
#   BSP_DIR=$("$ROOT/ci/bsp-dir.sh")
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if [ -n "${BSP_DIR:-}" ] && [ -d "$BSP_DIR" ]; then
	printf '%s\n' "$BSP_DIR"
elif [ -d "$ROOT/layers/meta-lubancat-bsp" ]; then
	printf '%s\n' "$ROOT/layers/meta-lubancat-bsp"
elif [ -d "$ROOT/../meta-lubancat-bsp" ]; then
	(CDPATH= cd -- "$ROOT/../meta-lubancat-bsp" && pwd)
else
	echo "error: meta-lubancat-bsp not found (checked BSP_DIR, layers/meta-lubancat-bsp, ../meta-lubancat-bsp)" >&2
	exit 1
fi
