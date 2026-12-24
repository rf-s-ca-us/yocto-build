# Base 层内核定制挂载点(priority 11, 晚于 BSP 层 priority 10 解析)。
# 只放操作系统底座必需的容器与 OTA 内核配置片段;
# 板级设备树与 display.cfg 归 meta-lubancat-bsp 维护,文件名全局唯一。

FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI:append:lubancat = " \
    file://container.cfg \
    file://ota.cfg \
"
