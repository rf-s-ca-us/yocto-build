# meta-base

硬件无关的 Yocto **scarthgap**（5.0 LTS）纯净底座 Layer（`DISTRO = "os-base"`，`os-image-base`），零 Rockchip / LubanCat 硬件依赖。

## 依赖

`LAYERDEPENDS_os-base = "core virtualization-layer rauc"`

## 内容

- `conf/distro/os-base.conf`：固定 `DISTRO_FEATURES = systemd + virtualization + rauc`
- `recipes-core/images/os-image-base.bb`：纯净底座镜像（不 inherit 任何芯片类）
- `recipes-core/ota/`：`ota-device-service`（从独立 Go 仓按 `SRCREV` 离线静态编译 `otad` + `otactl`）与 `rauc-mark-good.service` 屏蔽
- `recipes-core/persistent/`：空白 `data` 分区格式化、只读密封、跨槽配置绑定与 `rauc-slot-hook`
- `recipes-containers/`：Podman 配置、`lubancat-mode-{base,vision,meetup}.target`、`lubancat-workload.slice` 与 `lubancat-mode` CLI
- `recipes-core/network/`、`recipes-connectivity/lubancat-wifi/`、`recipes-core/ssh-authkeys/`：通用网络、NTP、Wi-Fi 与 SSH 公钥接入

## Maintainer & Patches

- Maintainer: rf-s-ca <300875045+rf-s-ca@users.noreply.github.com>
- Patches: Submit pull requests or patches via https://github.com/rf-s-ca-us/yocto-build
