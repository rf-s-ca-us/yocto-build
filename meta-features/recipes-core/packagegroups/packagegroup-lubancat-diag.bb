SUMMARY = "Optional L2 diagnostic blackbox service (diagd + diagctl)"
LICENSE = "MIT"

PACKAGE_ARCH = "all"

inherit packagegroup features_check

REQUIRED_DISTRO_FEATURES = "systemd"

RDEPENDS:${PN} = "diag-device-service"
