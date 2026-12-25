SUMMARY = "硬件无关的 Go 板端 OTA 守护服务 (otad + otactl)"
DESCRIPTION = "从独立公开仓 ota-device-service 按固定 SRCREV 拉取源码并以纯标准库静态编译。\
提供单状态机串行互斥的 otad 守护进程与 otactl CLI（Unix Domain Socket + /run/ota-device/state.json）。\
板级配置 /etc/ota-device/config.json 与 RAUC system.conf/keyring.pem 由 BSP 层提供。"

LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://LICENSE;md5=f680a5ead36a34b51c8e2f1d88e87bbb"

GO_IMPORT = "github.com/rf-s-ca-us/ota-device-service"
SRC_URI = "git://github.com/rf-s-ca-us/ota-device-service.git;protocol=https;branch=main;destsuffix=git/src/${GO_IMPORT} \
           file://10-persistent.conf \
"
SRCREV = "782e3c9c6f2abced42774f36a6dba39086c1ab94"

S = "${WORKDIR}/git/src/${GO_IMPORT}"

inherit go systemd features_check
REQUIRED_DISTRO_FEATURES = "systemd"

RDEPENDS:${PN} = "rauc libubootenv-bin"

# OTA_VERSION 由 CI build.yml 写入 local.conf(run_number-sha8)，本地构建默认 "0"。
OTA_VERSION ??= "0"

SYSTEMD_PACKAGES = "${PN}"
SYSTEMD_SERVICE:${PN} = "otad.service"
SYSTEMD_AUTO_ENABLE = "enable"

# 静态 Go 二进制不经外部链接器生成 GNU_HASH，且 -trimpath 产物已裁调试符号。
INSANE_SKIP:${PN} += "ldflags already-stripped"

do_compile() {
	cd ${S}
	GO111MODULE=on GOPROXY=off GOSUMDB=off CGO_ENABLED=0 \
		${GO} build -trimpath -o ${B}/otad ./cmd/otad
}

do_install[vardeps] += "OTA_VERSION"

do_install() {
	install -D -m 0755 ${B}/otad ${D}${sbindir}/otad
	install -d ${D}${bindir}
	ln -sf ../sbin/otad ${D}${bindir}/otactl

	install -D -m 0644 ${S}/deploy/otad.service \
		${D}${systemd_system_unitdir}/otad.service
	install -D -m 0644 ${WORKDIR}/10-persistent.conf \
		${D}${sysconfdir}/systemd/system/otad.service.d/10-persistent.conf

	install -d ${D}${sysconfdir}
	echo "${OTA_VERSION}" > ${D}${sysconfdir}/ota-version

	# 屏蔽 meta-rauc 的 rauc-mark-good.service:它在 cmdline 含 rauc.slot 时
	# 会无条件 mark-good,绕过 otad 的开机自检与自动回退安全网。
	install -d ${D}${sysconfdir}/systemd/system
	ln -s /dev/null ${D}${sysconfdir}/systemd/system/rauc-mark-good.service
}

FILES:${PN} = "\
	${sbindir}/otad \
	${bindir}/otactl \
	${systemd_system_unitdir}/otad.service \
	${sysconfdir}/systemd/system/otad.service.d/10-persistent.conf \
	${sysconfdir}/ota-version \
	${sysconfdir}/systemd/system/rauc-mark-good.service \
"
