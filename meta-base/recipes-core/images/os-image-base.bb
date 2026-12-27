SUMMARY = "硬件无关的纯净可启动操作系统底座镜像"
DESCRIPTION = "只包含启动、网络/Wi-Fi/SSH、Podman + Quadlet 运行期模式与内存切片脚手架、\
RAUC + ota-device-service 独立板端 OTA 守护服务以及 data 分区持久化。\
不绑定任何芯片/板卡，不 inherit rockchip-image，板级驱动与配置文件由 BSP 层通过 \
IMAGE_CLASSES 与 MACHINE_ESSENTIAL_EXTRA_RDEPENDS 注入。"

require recipes-core/images/core-image-minimal.bb

# 自适应 rootfs 尺寸(内容 x 1.3 + 512 MiB)
IMAGE_OVERHEAD_FACTOR = "1.3"
IMAGE_ROOTFS_EXTRA_SPACE = "524288"
# RAUC adaptive=block-hash-index 要求 rootfs.ext4 字节数为 4096 整数倍。
IMAGE_ROOTFS_ALIGNMENT = "4"

# 底座 SSH 登录能力
IMAGE_FEATURES:append = " ssh-server-openssh"

# 内核模块
IMAGE_INSTALL:append = " kernel-modules"

# 容器运行时底座与 Quadlet 运行期模式切换
IMAGE_INSTALL:append = " podman lubancat-containers-conf lubancat-quadlet-modes"

# HTTPS / TLS 信任链
IMAGE_INSTALL:append = " curl ca-certificates"

# 基础网络、NTP、通用 Wi-Fi 与 SSH 公钥接入（板载无线驱动由 BSP 注入）
IMAGE_INSTALL:append = " lubancat-netcfg wpa-supplicant lubancat-wifi lubancat-ssh-authkeys"

# 硬件无关 OTA 底座与 U-Boot env 读写工具（fw_env.config / system.conf / config.json 由 BSP 注入）
IMAGE_INSTALL:append = " libubootenv libubootenv-bin rauc ota-device-service"

# 空白 data 分区首启格式化、跨槽持久配置与 journald 统一底座配置
IMAGE_INSTALL:append = " lubancat-persistent lubancat-journald-conf e2fsprogs-mke2fs"

lubancat_fstab_data() {
    if ! grep -q "^LABEL=data" ${IMAGE_ROOTFS}/etc/fstab; then
        echo "LABEL=data  /var/lib/containers  ext4  defaults,nofail,x-systemd.wants=lubancat-format-data.service,x-systemd.after=lubancat-format-data.service  0  2" >> ${IMAGE_ROOTFS}/etc/fstab
    fi
}
ROOTFS_POSTPROCESS_COMMAND:append = " lubancat_fstab_data;"
