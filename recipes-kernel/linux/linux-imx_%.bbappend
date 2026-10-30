FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SRC_URI += " \
    file://0001-input-add-cts-longpress-button.patch \
    file://0002-arm64-dts-imx93-evk-cts-board-wiring.patch \
    file://0003-arm64-dts-imx93-raise-thermal-trips.patch \
    file://0004-arm64-dts-imx93-add-cts-wlan-board.patch \
    file://0005-dt-bindings-net-realtek-led-config.patch \
    file://0006-net-phy-realtek-cts-led-policy.patch \
    file://0001-ip-net.cfg \
    file://0002-usb-mcp-led.cfg \
    file://0003-thermal-optimize.cfg \
    file://0004-bridge-tune.cfg \
    file://0005-bridge-fastpath.cfg \
    file://0006-extra-firmware.cfg \
    file://0007-cts-board.cfg \
    file://regulatory.db \
    file://regulatory.db.p7s \
 "
# NXP linux-imx_6.6.bb는 do_copy_defconfig가 SRC_URI fragment 머지를 덮어쓰므로
# DELTA_KERNEL_DEFCONFIG에 등록해야 do_merge_delta_config가 do_copy_defconfig 이후
# 머지한다.
# 순서 주의: 0005가 0004의 HZ_250 설정을 덮어쓰도록 마지막에 배치.
DELTA_KERNEL_DEFCONFIG:append = " \
    0001-ip-net.cfg \
    0002-usb-mcp-led.cfg \
    0003-thermal-optimize.cfg \
    0004-bridge-tune.cfg \
    0005-bridge-fastpath.cfg \
    0006-extra-firmware.cfg \
    0007-cts-board.cfg \
"

do_configure:append() {
    install -d ${S}/firmware
    install -m 0644 ${WORKDIR}/regulatory.db     ${S}/firmware/
    install -m 0644 ${WORKDIR}/regulatory.db.p7s ${S}/firmware/
}
