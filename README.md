# yocto-rk3566

用 Yocto **scarthgap**（5.0 LTS）与 Siemens **`kas`** 构建 RK3566（LubanCat1-BTB + 官方 BTB 底板）的纯系统打包集成仓。

## 三仓架构

| 仓库 | 定位 | 可见性 |
|---|---|---|
| `yocto-rk3566`（本仓） | OS 集成与打包产线（`kas/` + 同仓三层 Layer + 动态 CI 门禁） | 公开 |
| [`meta-hermes`](https://github.com/rf-s-ca-us/meta-hermes) | 独立 Yocto Layer 仓，承载 Hermes 原生五件套与 `packagegroup-hermes`（仅在 `kas/features/hermes.yml` 启用时按 SHA 拉取） | 公开 |
| [`rk3566-apps`](https://github.com/rf-s-ca-us/rk3566-apps) | 统一业务应用与树外驱动源码仓（`vision-station` 容器、`meetup-demo` 原生应用、`gimbal-pwm` 驱动源码） | 公开 |

## 仓内结构

| 路径 | 职责 |
|---|---|
| `kas/` | 声明式编排：`base.yml` 锁定 5 个第三方 layer SHA，`hw/*.yml` 切显示变体，`features/*.yml` 按需勾选包组，`profiles/*.yml` 提供命名组合 |
| `meta-lubancat-bsp/` | 硬件层（priority `10`）：machine、6 分区 `lubancat-ab.wks.in`、U-Boot 补丁、模块化 DTSI/DTS（`mipi7`/`hdmi`/`headless` + 可选 `gimbal`）、`rtl8821cu` 与外置源码的 `gimbal-pwm` 配方 |
| `meta-lubancat-base/` | 纯净底座层（priority `11`）：冻结 `DISTRO_FEATURES = systemd virtualization rauc`、6 分区真 A/B RAUC OTA、`data` 分区持久化、Podman + Quadlet 互斥模式切换（`lubancat-mode`）、`lubancat-image-base`、`container.cfg` + `ota.cfg` |
| `meta-lubancat-features/` | 可选功能包组层（priority `12`）：`devtools`、`tunnel`、`gimbal`、`meetup`（不含 Hermes，也不反向屏蔽底座服务） |
| `ci/` | 模块化动态门禁（`ci/checks/run.sh`）、仓库卫生门禁、slot/keyring/内核检查与 host 自测 |
| `docs/` | 私有文档 submodule（设计蓝图、交接、运维记录与 wiki） |

## 6 分区真 A/B OTA 与运行期模式切换

- **分区布局**（真源：`meta-lubancat-bsp/wic/lubancat-ab.wks.in`）：`uboot` + `boot_a` / `boot_b`（各 64 MiB）+ `rootfs_a` / `rootfs_b`（各 6729594 KiB）+ `data`（挂载 `/var/lib/containers`，`compatible=lubancat-rk3566-v2`）。
- **差分升级**：RAUC `verity` + `adaptive=block-hash-index`（4 KiB 对齐），老内核自动降级本地整包下载。
- **运行期秒切业务**：容器类应用（如 `vision-station`）通过 `/etc/containers/systemd/*.container`（Podman Quadlet）管理，使用 `lubancat-mode switch <base|vision|meetup>` 秒切，无需重编 Yocto。

## 快速开始（使用 `kas`）

```sh
python3 -m pip install kas

# 1. 查看任意 profile 合并结果（含仓库 SHA 与生效变量）
kas dump kas/profiles/base.yml
kas dump kas/profiles/daily.yml

# 2. 构建纯净底座（不拉 meta-hermes，无 commercial 许可放行）
kas build kas/profiles/base.yml

# 3. 构建日常全功能镜像（与原 main 功能等价，含 mipi7 + hermes + devtools + tunnel + gimbal）
kas build kas/profiles/daily.yml

# 4. 命令行自由拼装（无需新建 YAML）
kas build kas/base.yml:kas/hw/hdmi.yml:kas/features/tunnel.yml
```

## 宿主机要求

- 不能用 root 跑 bitbake；locale 需要 `en_US.UTF-8`
- host 工具：`chrpath cpio diffstat gawk lz4 zstd`
- `setup.sh` 现仅作为 `kas checkout` 的薄封装，layer SHA 唯一真源为 `kas/base.yml` 与 `kas/features/hermes.yml`。

## 卫生红线

本仓为公开仓，`.gitignore` 采用白名单式放行；第三方源码、模型、凭据与业务应用源码禁止入库。CI `gate` 作业自动执行 `ci/check-repo-hygiene.sh`。
