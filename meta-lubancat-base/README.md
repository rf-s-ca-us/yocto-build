# meta-lubancat-base

RK3566 最小自洽操作系统底座层（`BBFILE_PRIORITY = "11"`，单向依赖 `lubancat-bsp`）。

不依赖 `meta-lubancat-features` 或 `meta-hermes` 即可独立构建出具备以下能力的底座镜像 `lubancat-image-base`：

- 固定发行版策略（`DISTRO_FEATURES` 冻结为 `systemd virtualization rauc`，不再全局放开 `commercial` 许可）
- 网络、Wi-Fi、NTP、SSH 公钥接入
- 6 分区真 A/B RAUC OTA 客户端、自检回退与 `data` 分区持久化
- Podman 运行时配置与 Quadlet 运行期互斥模式切换脚手架（`lubancat-quadlet-modes`）
- 底座内核配置片段（`container.cfg`、`ota.cfg`）

## Maintainer & Patches

- Maintainer: rf-s-ca <300875045+rf-s-ca@users.noreply.github.com>
- Patches: Submit pull requests or patches via https://github.com/rf-s-ca-us/yocto-rk3566
