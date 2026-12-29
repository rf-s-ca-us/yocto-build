SUMMARY = "Meetup 7 寸 MIPI 屏 RAUC A/B 真机升级状态与进度展示系统"
DESCRIPTION = "屏显实现已迁移至独立通用仓 device-gui（LVGL 9 统一单二进制），本配方通过符号链接\
 /usr/bin/meetup-display -> device-gui 启用四态全屏兼容模式，并安装 meetup-ota 薄封装与\
 /etc/meetup-ui.json；通过 lubancat-mode-meetup.target + PartOf= 配合运行期模式切换。"

LICENSE = "MIT & Apache-2.0"
LIC_FILES_CHKSUM = "file://LICENSE;md5=760c9f6ceb1dc24bdc979e09131bc75b"

SRC_URI = "git://github.com/rf-s-ca-us/device-gui.git;protocol=https;branch=main \
           file://meetup-display.service"
SRCREV = "3adf125ec99eae24e9b8c30874e3687e7080d5a7"

S = "${WORKDIR}/git"

COMPATIBLE_HOST = "aarch64.*-linux"

MEETUP_UI_VERSION ?= "v1.0"
MEETUP_UI_THEME ?= "${@'verified' if d.getVar('MEETUP_UI_VERSION') == 'v1.1' else 'standby'}"
MEETUP_UI_SUBTITLE ?= "${@'OTA VERIFIED · HELLO SHENZHEN' if d.getVar('MEETUP_UI_VERSION') == 'v1.1' else 'RK3566 REMOTE READY'}"

inherit systemd features_check
REQUIRED_DISTRO_FEATURES = "systemd"

RDEPENDS:${PN} = "ota-device-service device-gui"

SYSTEMD_PACKAGES = "${PN}"
SYSTEMD_SERVICE:${PN} = "meetup-display.service"
SYSTEMD_AUTO_ENABLE = "enable"

do_compile() {
	:
}

do_install[vardeps] += "MEETUP_UI_VERSION MEETUP_UI_THEME MEETUP_UI_SUBTITLE"

do_install() {
	install -d ${D}${bindir}
	ln -sf device-gui ${D}${bindir}/meetup-display
	install -D -m 0755 ${S}/compat/meetup/meetup-ota ${D}/usr/local/bin/meetup-ota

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
