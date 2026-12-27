SUMMARY = "统一 journald 持久化配置并禁用 busybox-syslog/klogd 双写"
DESCRIPTION = "将 systemd-journald 设为唯一本地日志真源: 使用 Storage=auto、容量上限 160M、\
14 天保留与 SyncIntervalSec=5m 保护 eMMC；data 未挂载时自动退回 64M tmpfs。\
为 systemd-journal-flush.service 注入挂载时序 drop-in,并 mask busybox-syslog/klogd 消除双写。"

LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

SRC_URI = "file://50-lubancat.conf \
           file://10-persistent.conf \
"

S = "${WORKDIR}"

inherit features_check
REQUIRED_DISTRO_FEATURES = "systemd"

do_install() {
	install -d ${D}${sysconfdir}/systemd/journald.conf.d
	install -m 0644 ${WORKDIR}/50-lubancat.conf \
		${D}${sysconfdir}/systemd/journald.conf.d/50-lubancat.conf

	install -d ${D}${sysconfdir}/systemd/system/systemd-journal-flush.service.d
	install -m 0644 ${WORKDIR}/10-persistent.conf \
		${D}${sysconfdir}/systemd/system/systemd-journal-flush.service.d/10-persistent.conf

	ln -s /dev/null ${D}${sysconfdir}/systemd/system/busybox-syslog.service
	ln -s /dev/null ${D}${sysconfdir}/systemd/system/busybox-klogd.service
}

FILES:${PN} = "\
	${sysconfdir}/systemd/journald.conf.d/50-lubancat.conf \
	${sysconfdir}/systemd/system/systemd-journal-flush.service.d/10-persistent.conf \
	${sysconfdir}/systemd/system/busybox-syslog.service \
	${sysconfdir}/systemd/system/busybox-klogd.service \
"
