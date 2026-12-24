SUMMARY = "Optional vscode-server developer tools"
LICENSE = "MIT"

PACKAGE_ARCH = "${TUNE_PKGARCH}"
COMPATIBLE_HOST = "aarch64.*-linux"

inherit packagegroup

RDEPENDS:${PN} = "vscode-server"
