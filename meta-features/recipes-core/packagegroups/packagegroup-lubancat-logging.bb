SUMMARY = "Optional L1 real-time journald forwarding (Fluent Bit)"
LICENSE = "MIT"

PACKAGE_ARCH = "all"

inherit packagegroup features_check

REQUIRED_DISTRO_FEATURES = "systemd"

RDEPENDS:${PN} = "fluentbit lubancat-fluentbit"
