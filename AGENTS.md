# yocto-build — Agent 仓内约定

本仓定位、7 仓分层架构、目录结构和 `kas` 基本用法见 `README.md`，这里只写 AI 无法直接从代码推出来的硬规则与踩坑点。

## 硬约束与反模式

- **公开仓红线**：严禁提交密钥、实机私密地址、内部运维笔记或业务应用源码；私有设计稿、交接、已知坑与实机记录一律放私有子模块 `docs/`（`yocto-build-docs`）。
- **`meta-base` 保持零硬件依赖**：`LAYERDEPENDS_os-base = "core virtualization-layer rauc"`，禁止 `inherit rockchip-image`；硬件类与板级包由 `meta-lubancat-bsp` 注入。
- **锁定 40 位 SHA**：第三方 layer、BSP 与业务仓统一在 `kas/base.yml` / `kas/features/*.yml` 或配方 `SRCREV` 锁 40 位 SHA，禁止浮动分支或把外仓源码拷入本仓。
- **不把本机特征写进仓内 conf**（如 `CONNECTIVITY_CHECK_URIS`、`INHERIT:remove = "uninative"`）；不在业务仓另写 RAUC 安装脚本（板端 OTA 唯一真源是 `ota-device-service`）。
- **改动 `DISTRO` / `DISTRO_FEATURES` 会击穿 R2 sstate 缓存**；日常业务优先走 Podman Quadlet 容器或独立仓 `SRCREV` 走 OTA 快轨。

## 验证与出门

- **主构建路径是 GitHub Actions CI（`build.yml`，sstate 命中约 14 分钟），不是本机。**
- **Host 必跑门禁**（无 Yocto 环境即可执行）：
  `ci/check-repo-hygiene.sh`、`ci/test-kas-profiles.sh`、`ci/test-quadlet-modes.sh`、`ci/test-dynamic-checks.sh`、`ci/test-persistent.sh`、`python3 ci/test-ab-boot.py`、`ci/test-rauc-signing-key.sh`、`ci/test-ci-guards.sh`、`ci/test-rootfs-slot.sh`、`ci/test-boot-slot.sh`。
- **“构建通过”不等于“产物正确”**：验收以 `ci/checks/run.sh`、槽位尺寸门禁及必要时的实机 `ci/board-acceptance.sh` 为准。
- **推送 `main` 提醒**：涉及非文档改动时，push `main` 会触发 CI 并在通过后发布 `stable-v2` OTA，须持续追踪 CI 至终态；遇到构建坑先查 `docs/known-issues/`。
- **commit 风格**：`feat(layer):` / `fix(ci):` / `refactor(arch):` / `ci:` / `docs:`。
