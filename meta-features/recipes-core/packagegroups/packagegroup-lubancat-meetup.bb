SUMMARY = "Optional Meetup 7-inch MIPI RAUC OTA display demo"
LICENSE = "MIT"

PACKAGE_ARCH = "${TUNE_PKGARCH}"
COMPATIBLE_HOST = "aarch64.*-linux"

inherit packagegroup

RDEPENDS:${PN} = "meetup-demo"
