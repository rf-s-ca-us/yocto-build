SUMMARY = "Optional reverse SSH tunnel systemd unit"
LICENSE = "MIT"

PACKAGE_ARCH = "all"

inherit packagegroup features_check

REQUIRED_DISTRO_FEATURES = "systemd"

RDEPENDS:${PN} = "lubancat-reverse-ssh"
