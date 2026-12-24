SUMMARY = "Optional reverse SSH tunnel systemd unit"
LICENSE = "MIT"

PACKAGE_ARCH = "all"

inherit packagegroup

RDEPENDS:${PN} = "lubancat-reverse-ssh"
