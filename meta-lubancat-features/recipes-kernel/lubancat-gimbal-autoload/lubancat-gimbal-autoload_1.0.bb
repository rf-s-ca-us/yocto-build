SUMMARY = "Enable boot-time autoload for gimbal_pwm kernel module"
DESCRIPTION = "按需启用 gimbal_pwm 自动加载，避免在未启用云台功能的镜像中强制插入驱动。"

LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

SRC_URI = "file://gimbal-pwm.conf"

S = "${WORKDIR}"

COMPATIBLE_MACHINE = "rk3566-lubancat"
RDEPENDS:${PN} = "kernel-module-gimbal-pwm"

do_install() {
    install -D -m 0644 ${WORKDIR}/gimbal-pwm.conf \
        ${D}${sysconfdir}/modules-load.d/gimbal-pwm.conf
}

FILES:${PN} = "${sysconfdir}/modules-load.d/gimbal-pwm.conf"
