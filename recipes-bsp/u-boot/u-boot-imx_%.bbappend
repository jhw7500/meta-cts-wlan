FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

# u-boot.inc / u-boot-imx-common_2023.04.inc 어디에도 merge_config 경로가 없어
# .cfg fragment는 fetch만 되고 병합되지 않는다. defconfig 변경은 patch로 넣는다
# (0001의 CONFIG_ETHPRIME).
SRC_URI += " \
    file://0001-arm-dts-imx93-evk-cts-board-wiring.patch \
    file://0002-arm-dts-imx93-raise-thermal-trips.patch \
    file://0003-configs-imx93-usbtty-console.patch \
    file://0004-arm-dts-imx93-add-cts-wlan-board.patch \
"

# 1GB LPDDR4 시험 이미지에서만 적용한다 (conf/lpddr4-1gb.conf 를 지정했을 때).
SRC_URI:append:lpddr4-1gb = " file://0005-board-imx93_evk-lpddr4x-1gb-single-rank.patch"
