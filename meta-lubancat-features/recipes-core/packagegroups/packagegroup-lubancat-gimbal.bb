SUMMARY = "Optional RK3566 two-axis PWM gimbal driver and autoload"
LICENSE = "MIT"

PACKAGE_ARCH = "${MACHINE_ARCH}"
COMPATIBLE_MACHINE = "rk3566-lubancat"

inherit packagegroup

RDEPENDS:${PN} = "\
    kernel-module-gimbal-pwm \
    lubancat-gimbal-autoload \
"
