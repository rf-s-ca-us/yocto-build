SUMMARY = "L1 实时日志雷达配置 (Fluent Bit 读 journald 过滤推送)"
DESCRIPTION = "复用 meta-oe 的 fluentbit(1.9.7),通过独立配置文件与 td-agent-bit.service drop-in \
仅推送 PRIORITY<=4 告警与核心白名单服务日志（排除 rk3566-gimbal）,带 64M 断网磁盘缓冲。\
凭据仅从 /var/lib/containers/persistent/diag/ingest.env 读取,不进公开镜像。"

LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

SRC_URI = "file://fluent-bit.conf \
           file://10-lubancat.conf \
"

S = "${WORKDIR}"

inherit features_check
REQUIRED_DISTRO_FEATURES = "systemd"

RDEPENDS:${PN} = "fluentbit"

do_install() {
	install -d ${D}${sysconfdir}/lubancat-fluentbit
	install -m 0644 ${WORKDIR}/fluent-bit.conf \
		${D}${sysconfdir}/lubancat-fluentbit/fluent-bit.conf

	install -d ${D}${sysconfdir}/systemd/system/td-agent-bit.service.d
	install -m 0644 ${WORKDIR}/10-lubancat.conf \
		${D}${sysconfdir}/systemd/system/td-agent-bit.service.d/10-lubancat.conf
}

FILES:${PN} = "\
	${sysconfdir}/lubancat-fluentbit/fluent-bit.conf \
	${sysconfdir}/systemd/system/td-agent-bit.service.d/10-lubancat.conf \
"
