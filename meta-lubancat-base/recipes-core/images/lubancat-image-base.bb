SUMMARY = "rk3566-lubancat 纯净可启动操作系统底座镜像"
DESCRIPTION = "只包含启动、网络/Wi-Fi/SSH、6 分区真 A/B RAUC OTA、data 分区持久化与\
Podman + Quadlet 运行期模式脚手架；任何上层业务功能均通过 kas/features/*.yml\
与 CORE_IMAGE_EXTRA_INSTALL 按需拼装，不再硬塞进底座镜像。"

require recipes-core/images/core-image-minimal.bb

# rockchip-image 负责生成 ext4/wic、触发 u-boot 构建并产出 Rockchip parameter / update.img。
inherit rockchip-image

# 不再生成冗余 rootfs.tar.gz;CI 镜像内容自查改为 debugfs 直接读取 rootfs.ext4。
IMAGE_FSTYPES:remove = "tar.gz"

# CI OTA 快轨可置 LUBANCAT_FLASH_IMAGES = "0" 跳过整盘 wic/update.img 打包;
# 默认 "1" 保持本地与全量烧录轨行为不变。
LUBANCAT_FLASH_IMAGES ?= "1"
IMAGE_FSTYPES:remove = "${@'wic' if d.getVar('LUBANCAT_FLASH_IMAGES') == '0' else ''}"

# 本板无 UFS;meta-rockchip 用分号紧连拼接 IMAGE_POSTPROCESS_COMMAND,空函数覆写禁用。
do_image_wic_ufs() {
	:
}

# 自适应 rootfs 尺寸(内容 x 1.3 + 512 MiB),同时从 BSP 层的 wks 动态读取
# 槽位上限作为 IMAGE_ROOTFS_MAXSIZE 硬门禁。
IMAGE_OVERHEAD_FACTOR = "1.3"
IMAGE_ROOTFS_EXTRA_SPACE = "524288"
# RAUC adaptive=block-hash-index 要求 rootfs.ext4 字节数为 4096 整数倍。
IMAGE_ROOTFS_ALIGNMENT = "4"

python () {
    import os
    import re

    wks_file = d.getVar("WKS_FILE") or ""
    if "lubancat-ab" not in wks_file:
        return

    wks = bb.utils.which(d.getVar("BBPATH"), os.path.join("wic", wks_file))
    if not wks or not os.path.isfile(wks):
        bb.fatal("找不到 A/B 分区表: wic/%s (BBPATH=%s)" % (wks_file, d.getVar("BBPATH")))

    sizes = []
    with open(wks, "r", encoding="utf-8") as handle:
        for raw in handle:
            line = raw.split("#", 1)[0]
            if "--part-name rootfs_a" not in line and "--part-name rootfs_b" not in line:
                continue
            match = re.search(r"--fixed-size\s+(\d+)[kK](?:\s|$)", line)
            if not match:
                bb.fatal("rootfs 槽缺少 --fixed-size <KiB>k: %s" % raw.rstrip())
            sizes.append(int(match.group(1)))

    if len(sizes) != 2 or sizes[0] != sizes[1]:
        bb.fatal("rootfs_a 与 rootfs_b 的 --fixed-size 必须相同且各有一个,实为 %s" % sizes)

    slot = sizes[0]
    d.setVar("IMAGE_ROOTFS_MAXSIZE", str(slot))
    bb.note("A/B rootfs 槽上限 %d KiB (wks=%s)" % (slot, wks))
}

# 底座 SSH 登录能力
IMAGE_FEATURES:append = " ssh-server-openssh"

# 内核模块
IMAGE_INSTALL:append = " kernel-modules"

# 容器运行时底座与 Quadlet 运行期模式切换
IMAGE_INSTALL:append = " podman lubancat-containers-conf lubancat-quadlet-modes"

# HTTPS / TLS 信任链
IMAGE_INSTALL:append = " curl ca-certificates"

# 基础网络、NTP、板载 Wi-Fi 驱动与 SSH 公钥接入
IMAGE_INSTALL:append = " lubancat-netcfg kernel-module-8821cu wpa-supplicant lubancat-wifi lubancat-ssh-authkeys"

# 6 分区真 A/B RAUC OTA 底座与 U-Boot env 读写工具
IMAGE_INSTALL:append = " libubootenv libubootenv-bin lubancat-fw-env rauc lubancat-rauc-conf lubancat-ota"

# 空白 data 分区首启格式化与跨槽持久配置
IMAGE_INSTALL:append = " lubancat-persistent e2fsprogs-mke2fs"

lubancat_fstab_data() {
    if ! grep -q "^LABEL=data" ${IMAGE_ROOTFS}/etc/fstab; then
        echo "LABEL=data  /var/lib/containers  ext4  defaults,nofail,x-systemd.wants=lubancat-format-data.service,x-systemd.after=lubancat-format-data.service  0  2" >> ${IMAGE_ROOTFS}/etc/fstab
    fi
}
ROOTFS_POSTPROCESS_COMMAND:append = " lubancat_fstab_data;"
