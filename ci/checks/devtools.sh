#!/bin/sh
# devtools Feature 门禁(仅当 LUBANCAT_FEATURES 含 devtools 时执行)。
set -eu

MANIFEST=${MANIFEST:-}
if [ -z "$MANIFEST" ] || [ ! -f "$MANIFEST" ]; then
	echo "::error::[devtools] 缺少 MANIFEST"
	exit 1
fi
if ! grep -qE '^vscode-server[[:space:]]' "$MANIFEST"; then
	echo "::error::[devtools] manifest 缺 vscode-server"
	exit 1
fi
