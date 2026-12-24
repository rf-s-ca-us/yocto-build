# rauc bundle 打包(CI 侧)要在 runner 上调外部 mksquashfs(RAUC v1.15.2
# src/bundle.c create_bundle -> g_spawn "mksquashfs")。meta-rauc 把
# squashfs-tools-native 放在 RRECOMMENDS —— native 的 RRECOMMENDS 不会 stage
# 进 rauc-native 的 recipe-sysroot-native。限定到 lubancat distro 以保持
# yocto-check-layer 在通用 distro 下不改写基线签名。
DEPENDS:append:lubancat = " squashfs-tools-native"
