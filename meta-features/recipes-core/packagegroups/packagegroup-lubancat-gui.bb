SUMMARY = "Optional hardware-agnostic LVGL 9 device GUI (dashboard + systemd service)"
LICENSE = "MIT"

PACKAGE_ARCH = "all"

inherit packagegroup features_check

REQUIRED_DISTRO_FEATURES = "systemd"

RDEPENDS:${PN} = "device-gui device-gui-systemd"
