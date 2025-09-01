#do_compile:append() {
#    cp ${THISDIR}/files/usbtty.env ${B}/
#}

FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SRC_URI:append = " \
    file://0001-uboot-cantops-bsp.patch \
    file://0002-uboot-pmic-usbconsole.patch \
    file://0003-clean-node.patch \
"

SRC_URI:append = " \
    file://0001-cts-bsp.cfg \
"

