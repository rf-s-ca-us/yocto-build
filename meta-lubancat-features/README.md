# meta-lubancat-features

RK3566 可选功能包组层（`BBFILE_PRIORITY = "12"`，单向依赖 `lubancat-base`）。

**不含 Hermes**：Hermes 五件套已独立拆至公开层仓 `meta-hermes`，仅在 `kas/features/hermes.yml` 启用时按 SHA 拉取。

本层提供 4 个可独立开关的 `packagegroup`（由 `kas/features/*.yml` 通过 `CORE_IMAGE_EXTRA_INSTALL` 装配）：

| 包组 | 包含内容 | 源码来源 |
|---|---|---|
| `packagegroup-lubancat-devtools` | `vscode-server` | 官方预编译 tarball（SHA 钉死） |
| `packagegroup-lubancat-tunnel` | `lubancat-reverse-ssh`（通用 systemd 守卫单元，无凭据） | 本层 |
| `packagegroup-lubancat-gimbal` | `kernel-module-gimbal-pwm` + `lubancat-gimbal-autoload` | 公开仓 `rk3566-apps/drivers/gimbal-pwm` |
| `packagegroup-lubancat-meetup` | `meetup-demo`（无反向 `/dev/null` 屏蔽底座服务） | 公开仓 `rk3566-apps/apps/meetup-demo` |

## Maintainer & Patches

- Maintainer: rf-s-ca <300875045+rf-s-ca@users.noreply.github.com>
- Patches: Submit pull requests or patches via https://github.com/rf-s-ca-us/yocto-rk3566
