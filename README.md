# yocto-build

用 Yocto **scarthgap**（5.0 LTS）与 Siemens **`kas`** 构建嵌入式 Linux 镜像的纯系统集成与 CI 产线仓，硬件无关（`DISTRO = "os-base"`，`os-image-base`）。

## 五仓单向分层架构

| 仓库 | 定位 | 可见性 |
|---|---|---|
| `yocto-build`（本仓） | 纯 OS 集成与打包产线（`kas/` + 硬件无关 `meta-base` / `meta-features` + 动态 CI 门禁） | 公开 |
| [`meta-lubancat-bsp`](https://github.com/rf-s-ca-us/meta-lubancat-bsp) | RK3566 硬件 BSP Layer（machine、6 分区 `wks`、U-Boot/DTS、内核片段、`fw_env`、`rauc-conf`、板级 `/etc/ota-device/config.json`） | 公开 |
| [`ota-device-service`](https://github.com/rf-s-ca-us/ota-device-service) | 硬件无关板端 OTA 守护服务（纯标准库 Go，`otad` + `otactl` 单静态二进制，UDS + `/run/ota-device/state.json`） | 公开 |
| [`diag-device-service`](https://github.com/rf-s-ca-us/diag-device-service) | 硬件无关板端故障黑匣子诊断服务（纯标准库 Go，`diagd` + `diagctl` 单静态二进制） | 公开 |
| [`device-gui`](https://github.com/rf-s-ca-us/device-gui) | 硬件无关轻量级嵌入式 Linux 设备 GUI（纯 C99 + LVGL v9.2.2，`/dev/fb0` + `evdev` 5 页触控控制台与 `meetup-display` 兼容模式） | 公开 |
| [`meta-hermes`](https://github.com/rf-s-ca-us/meta-hermes) | 独立 Yocto Layer 仓，承载 Hermes 原生五件套（仅在 `kas/features/hermes.yml` 启用时按 SHA 拉取） | 公开 |
| [`rk3566-apps`](https://github.com/rf-s-ca-us/rk3566-apps) | RK3566 业务应用与树外驱动源码仓（`vision-station` 容器、`gimbal-pwm` 驱动源码） | 公开 |

云端管控由独立的 `ota-cloud-service` 仓承担，经反向 SSH 优先调用板端 `otactl`（兼容旧镜像回退）。

## 仓内结构

| 路径 | 职责 |
|---|---|
| `kas/` | 声明式编排：`base.yml` 锁定 5 个第三方 layer + `meta-lubancat-bsp` 的 40 位 SHA，`hw/*.yml` 切显示变体，`features/*.yml` 按需勾选包组，`profiles/*.yml` 提供命名组合 |
| `meta-base/` | 硬件无关纯净底座层（priority `11`，`LAYERDEPENDS = core virtualization-layer rauc`）：`os-base` distro、`os-image-base`、`ota-device-service`、`data` 分区持久化与 `rauc-slot-hook`、Podman + Quadlet 模式与内存切片 |
| `meta-features/` | 硬件无关可选功能包组层（priority `12`）：`devtools`、`tunnel`、`gimbal`、`logging`、`diag`、`gui`、`meetup` |
| `ci/` | 模块化动态门禁（`ci/checks/run.sh`）、仓库卫生门禁、slot/keyring/内核检查与 host 自测 |
| `docs/` | 私有文档 submodule（设计蓝图、交接、运维记录与 wiki） |

## 快速开始（使用 `kas`）

```sh
python3 -m pip install kas

# 1. 查看任意 profile 合并结果（含仓库 SHA 与生效变量）
kas dump kas/profiles/base.yml
kas dump kas/profiles/daily.yml

# 2. 构建纯净底座（不拉 meta-hermes，无 commercial 许可放行）
kas build kas/profiles/base.yml

# 3. 构建日常全功能镜像（mipi7 + hermes + devtools + tunnel + gimbal）
kas build kas/profiles/daily.yml
```

## 宿主机要求

- 不能用 root 跑 bitbake；locale 需要 `en_US.UTF-8`
- host 工具：`chrpath cpio diffstat gawk lz4 zstd`
- `setup.sh` 现仅作为 `kas checkout` 的薄封装，layer SHA 唯一真源为 `kas/base.yml` 与 `kas/features/hermes.yml`。

## 卫生红线

本仓为公开仓，`.gitignore` 采用白名单式放行；板级 BSP、第三方源码、模型、凭据与业务应用源码禁止入库。CI `gate` 作业自动执行 `ci/check-repo-hygiene.sh`。
