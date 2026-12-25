SUMMARY = "Podman Quadlet 目录与运行期互斥模式切换脚手架"
DESCRIPTION = "创建 /etc/containers/systemd 供 Podman Quadlet 自动发现 .container 单元，\
并提供互斥的 lubancat-mode-{base,vision,meetup}.target、lubancat-workload.slice 与 lubancat-mode CLI，\
在不重启、不刷 OTA 槽、不误杀 SSH/网络的前提下秒切业务模式。"

LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

SRC_URI = "file://lubancat-mode-base.target \
           file://lubancat-mode-vision.target \
           file://lubancat-mode-meetup.target \
           file://lubancat-workload.slice \
           file://lubancat-mode"

S = "${WORKDIR}"

inherit features_check
REQUIRED_DISTRO_FEATURES = "systemd"

RDEPENDS:${PN} = "podman"

do_install() {
	install -d ${D}${sysconfdir}/containers/systemd
	install -d ${D}${systemd_system_unitdir}
	install -m 0644 ${WORKDIR}/lubancat-mode-base.target ${D}${systemd_system_unitdir}/
	install -m 0644 ${WORKDIR}/lubancat-mode-vision.target ${D}${systemd_system_unitdir}/
	install -m 0644 ${WORKDIR}/lubancat-mode-meetup.target ${D}${systemd_system_unitdir}/
	install -m 0644 ${WORKDIR}/lubancat-workload.slice ${D}${systemd_system_unitdir}/
	install -D -m 0755 ${WORKDIR}/lubancat-mode ${D}/usr/local/bin/lubancat-mode
}

FILES:${PN} = "\
	${sysconfdir}/containers/systemd \
	${systemd_system_unitdir}/lubancat-mode-base.target \
	${systemd_system_unitdir}/lubancat-mode-vision.target \
	${systemd_system_unitdir}/lubancat-mode-meetup.target \
	${systemd_system_unitdir}/lubancat-workload.slice \
	/usr/local/bin/lubancat-mode \
"
