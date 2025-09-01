FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SRC_URI:append = " \
    file://0001-kernel-cantops-bsp.patch \
    file://0002-add-led.patch \
"

SRC_URI:append = " \
    file://0001-ip-net.cfg \
    file://0002-usb-mcp-led.cfg \
"

DELTA_KERNEL_DEFCONFIG:append = " \
    0001-ip-net.cfg \
    0002-usb-mcp-led.cfg \
"
