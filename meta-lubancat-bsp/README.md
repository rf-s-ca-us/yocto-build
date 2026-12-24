# meta-lubancat-bsp

RK3566（LubanCat1-BTB + 官方 BTB 底板）硬件支持层（`BBFILE_PRIORITY = "10"`）。

只包含硬件与启动相关元数据，不承载发行版策略、OTA 客户端或上层业务：

- `conf/machine/rk3566-lubancat.conf`：machine 定义、UUID 真源与可组合 `LUBANCAT_HW_DISPLAY` / `LUBANCAT_HW_GIMBAL`
- `wic/lubancat-ab.wks.in`：6 分区真 A/B 布局（`uboot` + `boot_a/b` + `rootfs_a/b` + `data`）
- `recipes-bsp/u-boot/`：eMMC env 落盘与双 `boot` / `rootfs` 槽位路由补丁
- `recipes-kernel/linux/`：模块化设备树（`base.dtsi` + `mipi7`/`hdmi`/`headless`/`gimbal` 变体）与 `display.cfg`
- `recipes-kernel/rtl8821cu/`：板载 USB Wi-Fi 驱动
- `recipes-kernel/gimbal-pwm/`：仅保留配方，源码经 `git://` + `SRCREV` 从公开仓 `rk3566-apps` 拉取，默认不强制 autoload

## Maintainer & Patches

- Maintainer: rf-s-ca <300875045+rf-s-ca@users.noreply.github.com>
- Patches: Submit pull requests or patches via https://github.com/rf-s-ca-us/yocto-rk3566
