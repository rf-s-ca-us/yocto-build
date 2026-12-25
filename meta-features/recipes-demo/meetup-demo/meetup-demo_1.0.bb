SUMMARY = "Meetup 7 寸 MIPI 屏 RAUC A/B 真机升级状态与进度展示系统"
DESCRIPTION = "源码外置至公开仓 rk3566-apps/apps/meetup-demo，本配方按固定 SRCREV 拉取编译。\
meetup-ota 已薄封装为调用 ota-device-service 的 otactl，meetup-display 直接消费 \
/run/ota-device/state.json；通过 lubancat-mode-meetup.target + PartOf= 配合运行期模式切换。"

LICENSE = "MIT & Apache-2.0"
LIC_FILES_CHKSUM = "file://LICENSE;md5=78aacbba87ca7f29bc1dbf80dcf79957"

# 注：待 rk3566-apps 的 feat/ota-device-service-and-modes 合入 main 后，将 branch 恢复为 main。
SRC_URI = "git://github.com/rf-s-ca-us/rk3566-apps.git;protocol=https;branch=feat/ota-device-service-and-modes \
           file://meetup-display.service"
SRCREV = "a51d4e646551e9a39492b797088b4e0608505de2"

S = "${WORKDIR}/git/apps/meetup-demo"

COMPATIBLE_HOST = "aarch64.*-linux"

MEETUP_UI_VERSION ?= "v1.0"
MEETUP_UI_THEME ?= "${@'verified' if d.getVar('MEETUP_UI_VERSION') == 'v1.1' else 'standby'}"
MEETUP_UI_SUBTITLE ?= "${@'OTA VERIFIED · HELLO SHENZHEN' if d.getVar('MEETUP_UI_VERSION') == 'v1.1' else 'RK3566 REMOTE READY'}"

inherit systemd features_check
REQUIRED_DISTRO_FEATURES = "systemd"

RDEPENDS:${PN} = "ota-device-service"

SYSTEMD_PACKAGES = "${PN}"
SYSTEMD_SERVICE:${PN} = "meetup-display.service"
SYSTEMD_AUTO_ENABLE = "enable"

do_compile() {
	oe_runmake CC="${CC}" CFLAGS="${CFLAGS}" LDFLAGS="${LDFLAGS}" meetup-display
}

do_install[vardeps] += "MEETUP_UI_VERSION MEETUP_UI_THEME MEETUP_UI_SUBTITLE"

do_install() {
	install -D -m 0755 ${S}/meetup-display ${D}${bindir}/meetup-display
	install -D -m 0755 ${S}/meetup-ota ${D}/usr/local/bin/meetup-ota

	install -d ${D}${sysconfdir}
	printf '{"version":"%s","theme":"%s","subtitle":"%s"}\n' \
		"${MEETUP_UI_VERSION}" "${MEETUP_UI_THEME}" "${MEETUP_UI_SUBTITLE}" \
		> ${D}${sysconfdir}/meetup-ui.json
	chmod 0644 ${D}${sysconfdir}/meetup-ui.json

	install -D -m 0644 ${WORKDIR}/meetup-display.service \
		${D}${systemd_system_unitdir}/meetup-display.service

	# meetup 镜像默认开机进入 lubancat-mode-meetup.target；切换至 base/vision 时由 PartOf= 干净停止屏幕进程。
	install -d ${D}${sysconfdir}/systemd/system/multi-user.target.wants
	ln -sf ${systemd_system_unitdir}/lubancat-mode-meetup.target \
		${D}${sysconfdir}/systemd/system/multi-user.target.wants/lubancat-mode-meetup.target
}

FILES:${PN} = "\
	${bindir}/meetup-display \
	/usr/local/bin/meetup-ota \
	${sysconfdir}/meetup-ui.json \
	${systemd_system_unitdir}/meetup-display.service \
	${sysconfdir}/systemd/system/multi-user.target.wants/lubancat-mode-meetup.target \
"
