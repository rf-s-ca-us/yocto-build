SUMMARY = "硬件无关的 Go 板端故障黑匣子诊断服务 (diagd + diagctl)"
DESCRIPTION = "从独立公开仓 diag-device-service 按固定 SRCREV 拉取源码并以纯标准库静态编译。\
提供白名单采集、硬黑名单守卫、统一脱敏、≤200M 本地队列与 5 类触发器。\
仅为核心运维单元挂载 OnFailure=diag-capture@%n.service,严禁触碰 rk3566-gimbal。"

LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://LICENSE;md5=f680a5ead36a34b51c8e2f1d88e87bbb"

GO_IMPORT = "github.com/rf-s-ca-us/diag-device-service"
SRC_URI = "git://github.com/rf-s-ca-us/diag-device-service.git;protocol=https;branch=main;destsuffix=git/src/${GO_IMPORT} \
           file://10-persistent.conf \
           file://10-onfailure-diag.conf \
"
SRCREV = "1d2b36045f145d1f29a3f86f051c3ffabeadae13"

S = "${WORKDIR}/git/src/${GO_IMPORT}"

inherit go systemd features_check
REQUIRED_DISTRO_FEATURES = "systemd"

SYSTEMD_PACKAGES = "${PN}"
SYSTEMD_SERVICE:${PN} = "diagd.service diag-periodic.timer"
SYSTEMD_AUTO_ENABLE = "enable"

INSANE_SKIP:${PN} += "ldflags already-stripped"

do_compile() {
	cd ${S}
	GO111MODULE=on GOPROXY=off GOSUMDB=off CGO_ENABLED=0 \
		${GO} build -trimpath -o ${B}/diagd ./cmd/diagd
}

do_install() {
	install -D -m 0755 ${B}/diagd ${D}${sbindir}/diagd
	install -d ${D}${bindir}
	ln -sf ../sbin/diagd ${D}${bindir}/diagctl

	install -D -m 0644 ${S}/deploy/config.example.json ${D}${sysconfdir}/diag-device/config.json
	install -D -m 0644 ${S}/deploy/diagd.service ${D}${systemd_system_unitdir}/diagd.service
	install -D -m 0644 ${S}/deploy/diag-capture@.service ${D}${systemd_system_unitdir}/diag-capture@.service
	install -D -m 0644 ${S}/deploy/diag-periodic.service ${D}${systemd_system_unitdir}/diag-periodic.service
	install -D -m 0644 ${S}/deploy/diag-periodic.timer ${D}${systemd_system_unitdir}/diag-periodic.timer
	install -D -m 0644 ${WORKDIR}/10-persistent.conf \
		${D}${sysconfdir}/systemd/system/diagd.service.d/10-persistent.conf

	# 仅为指定核心服务挂载 OnFailure= 触发黑匣子抓包（显式排除 rk3566-gimbal）
	for u in otad.service vps1-reverse-ssh.service mihomo.service hermes-gateway.service; do
		install -D -m 0644 ${WORKDIR}/10-onfailure-diag.conf \
			${D}${sysconfdir}/systemd/system/${u}.d/10-onfailure-diag.conf
	done
}

FILES:${PN} = "\
	${sbindir}/diagd \
	${bindir}/diagctl \
	${sysconfdir}/diag-device/config.json \
	${systemd_system_unitdir}/diagd.service \
	${systemd_system_unitdir}/diag-capture@.service \
	${systemd_system_unitdir}/diag-periodic.service \
	${systemd_system_unitdir}/diag-periodic.timer \
	${sysconfdir}/systemd/system/diagd.service.d/10-persistent.conf \
	${sysconfdir}/systemd/system/otad.service.d/10-onfailure-diag.conf \
	${sysconfdir}/systemd/system/vps1-reverse-ssh.service.d/10-onfailure-diag.conf \
	${sysconfdir}/systemd/system/mihomo.service.d/10-onfailure-diag.conf \
	${sysconfdir}/systemd/system/hermes-gateway.service.d/10-onfailure-diag.conf \
"
