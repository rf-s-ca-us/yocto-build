# meta-features

硬件无关的可选特性包组 Layer（priority `12`），叠加在 `meta-base` 之上，通过 `kas/features/*.yml` 按需勾选。

## 依赖

`LAYERDEPENDS_os-features = "core openembedded-layer os-base"`

## 内容

- `devtools`：`vscode-server` 等开发工具
- `tunnel`：`vps1-reverse-ssh.service`（含 `OOMScoreAdjust=-500` 与重启限频）
- `gimbal`：云台模块自动加载包组
- `logging`：`lubancat-fluentbit` 日志采集推送
- `diag`：`diag-device-service`（板端 L2 黑匣子诊断服务）
- `gui`：`device-gui` + `device-gui-systemd`（硬件无关 LVGL 9 五页触控控制台，与 `meetup-display.service` 互斥）
- `meetup`：`meetup-demo`（复用 `device-gui` 统一二进制，仅挂 `lubancat-mode-meetup.target` + `PartOf=`，默认开机进 `meetup` 模式，`meetup-ota` 薄封装 `otactl`）

## Maintainer & Patches

- Maintainer: rf-s-ca <300875045+rf-s-ca@users.noreply.github.com>
- Patches: Submit pull requests or patches via https://github.com/rf-s-ca-us/yocto-build
