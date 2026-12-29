SUMMARY = "硬件无关的轻量级嵌入式 Linux 设备 GUI (LVGL 9, /dev/fb0 + evdev)"
DESCRIPTION = "从独立公开仓 device-gui 与上游 LVGL v9.2.2 按固定 40 位 SHA 拉取并编译为统一单二进制。\
默认以 5 页触控运维控制台运行（对接 otad.sock / diagd.sock / backlight），\
通过 argv[0] 符号链接 /usr/bin/meetup-display 100% 兼容原有 meetup 四态全屏模式。\
拆分为 device-gui（二进制与配置）与 device-gui-systemd（开机自启服务）避免与 meetup-display 争抢 /dev/fb0。"

LICENSE = "MIT & Apache-2.0"
LIC_FILES_CHKSUM = "\
	file://LICENSE;md5=760c9f6ceb1dc24bdc979e09131bc75b \
	file://third_party/lvgl/LICENCE.txt;md5=bf1198c89ae87f043108cea62460b03a \
"

SRC_URI = "\
	git://github.com/rf-s-ca-us/device-gui.git;protocol=https;branch=main;name=gui \
	git://github.com/lvgl/lvgl.git;protocol=https;branch=release/v9.2;name=lvgl;destsuffix=git/third_party/lvgl \
"
SRCREV_gui = "3adf125ec99eae24e9b8c30874e3687e7080d5a7"
SRCREV_lvgl = "7f07a129e8d77f4984fff8e623fd5be18ff42e74"
SRCREV_FORMAT = "gui_lvgl"

PV = "0.1.0+git${SRCPV}"
S = "${WORKDIR}/git"

COMPATIBLE_HOST = "aarch64.*-linux"

inherit systemd features_check
REQUIRED_DISTRO_FEATURES = "systemd"

PACKAGES =+ "${PN}-systemd"
RDEPENDS:${PN}-systemd = "${PN}"

SYSTEMD_PACKAGES = "${PN}-systemd"
SYSTEMD_SERVICE:${PN}-systemd = "device-gui.service"
SYSTEMD_AUTO_ENABLE:${PN}-systemd = "enable"

do_compile() {
	oe_runmake -C ${S} \
		CC="${CC}" \
		AR="${AR}" \
		CFLAGS="${CFLAGS} -std=gnu99" \
		LDFLAGS="${LDFLAGS}" \
		BUILD_DIR="${B}" \
		${B}/device-gui
}

do_install() {
	install -D -m 0755 ${B}/device-gui ${D}${bindir}/device-gui
	install -D -m 0644 ${S}/deploy/config.example.json ${D}${sysconfdir}/device-gui/config.json
	install -D -m 0644 ${S}/deploy/device-gui.service ${D}${systemd_system_unitdir}/device-gui.service
}

FILES:${PN} = "\
	${bindir}/device-gui \
	${sysconfdir}/device-gui/config.json \
"

FILES:${PN}-systemd = "\
	${systemd_system_unitdir}/device-gui.service \
"
