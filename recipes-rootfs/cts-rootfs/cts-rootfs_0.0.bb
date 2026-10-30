
DESCRIPTION = "cts-rootfs installer"
LICENSE = "CLOSED"
LIC_FILES_CHKSUM = ""
RDEPENDS:${PN} += "bash libnl libnl-genl bluez5 libpcap"
DEPENDS += "dpkg-native"
FILESEXTRAPATHS:prepend = "${THISDIR}/files:"
#INSANE_SKIP:${PN} += "already-stripped"
#INSANE_SKIP:${PN} += "buildpaths"
#INSANE_SKIP:${PN} += "file-rdeps"
SRC_URI = " \
	   file://firmware/nxp/pcie9098_wlan_v1_.bin \
           file://firmware/nxp/pcieuart9098_combo_v1_.bin \
           file://firmware/nxp/region_power_cfg_raw_file.bin \
           file://firmware/nxp/txpower.bin \
           file://firmware/nxp/txpower.bin.dtsi \
           file://firmware/nxp/uartuart9098_bt_v1_.bin \
           file://firmware/nxp/wifi_mod_para_.conf \
           file://firmware/nxp/WlanCalData_ext_RD.conf \
           file://network/22-eth0.network \
           file://driver/moal.ko \
           file://driver/mlan.ko \
           "

#SRC_URI += "file://deb/wlan-package.tar;unpack=false"
SRC_URI += "file://deb/wlan.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.1.0.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.1.1.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.1.2.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.1.3.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.1.4.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.1.6.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.1.7.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.1.8.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.1.9.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.2.0.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.3.0.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.3.1.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.4.0.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.4.3.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.4.4.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.6.5.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.6.6.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.6.7.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.6.8.deb;unpack=false"
#SRC_URI += "file://deb/wlan-proc-0.6.9.deb;unpack=false"
#SRC_URI += "file://deb/wifi-manager_1.0.4_all.deb;unpack=false"
SRC_URI += "file://deb/mfgtool.tar;unpack=false"
#SRC_URI += "file://deb/webmin_usr.tar;unpack=false"
#SRC_URI += "file://deb/webmin_etc.tar;unpack=false"

do_install () {
    echo "DEBUG: checking contents of ${WORKDIR}"
    ls -al ${WORKDIR}

    install -d ${D}/opt/wlan/deb
    install -m 0644 -t ${D}/opt/wlan/deb/ ${WORKDIR}/deb/*
    #install -m 0644 ${WORKDIR}/deb/wlan.deb ${D}/opt/wlan/deb/wlan.deb
    #install -m 0644 ${WORKDIR}/deb/wlan-proc-0.0.1.deb ${D}/opt/wlan/deb/wlan-proc-0.0.1.deb
    #install -m 0644 ${WORKDIR}/deb/wlan-proc-0.0.4.deb ${D}/opt/wlan/deb/wlan-proc-0.0.4.deb
    #install -m 0644 ${WORKDIR}/deb/wifi-manager_1.0.2_all.deb ${D}/opt/wlan/deb/wifi-manager_1.0.2_all.deb
    #install -m 0644 ${WORKDIR}/deb/wifi-manager_1.0.4_all.deb ${D}/opt/wlan/deb/wifi-manager_1.0.4_all.deb
    #install -m 0644 ${WORKDIR}/deb/mfgtool.tar ${D}/opt/wlan/deb/mfgtool.tar

    install -d ${D}/usr/lib/firmware/nxp
    install -m 0644 ${WORKDIR}/firmware/nxp/pcie9098_wlan_v1_.bin ${D}/usr/lib/firmware/nxp/pcie9098_wlan_v1_.bin
    install -m 0644 ${WORKDIR}/firmware/nxp/pcieuart9098_combo_v1_.bin ${D}/usr/lib/firmware/nxp/pcieuart9098_combo_v1_.bin
    install -m 0644 ${WORKDIR}/firmware/nxp/region_power_cfg_raw_file.bin ${D}/usr/lib/firmware/nxp/region_power_cfg_raw_file.bin
    install -m 0644 ${WORKDIR}/firmware/nxp/txpower.bin ${D}/usr/lib/firmware/nxp/txpower.bin
    install -m 0644 ${WORKDIR}/firmware/nxp/txpower.bin.dtsi ${D}/usr/lib/firmware/nxp/txpower.bin.dtsi
    install -m 0644 ${WORKDIR}/firmware/nxp/uartuart9098_bt_v1_.bin ${D}/usr/lib/firmware/nxp/uartuart9098_bt_v1_.bin
    install -m 0644 ${WORKDIR}/firmware/nxp/wifi_mod_para_.conf ${D}/usr/lib/firmware/nxp/wifi_mod_para_.conf
    install -m 0644 ${WORKDIR}/firmware/nxp/WlanCalData_ext_RD.conf ${D}/usr/lib/firmware/nxp/WlanCalData_ext_RD.conf

    #install -d ${D}/lib/firmware/nxp/config
    #cd ${WORKDIR}/firmware/nxp/config
    #find . -type f -exec install -m 0644 {} ${D}/lib/firmware/nxp/config/{} \;

    #install -d ${D}/usr/local/bin
    #install -m 0755 ${WORKDIR}/bin/iw_new ${D}/usr/local/bin/iw_new
    #install -m 0755 ${WORKDIR}/bin/mlanutl ${D}/usr/local/bin/mlanutl
    #install -m 0755 ${WORKDIR}/bin/mlan2040coex ${D}/usr/local/bin/mlan2040coex
    #install -m 0755 ${WORKDIR}/bin/mlanconfig ${D}/usr/local/bin/mlanconfig
    #install -m 0755 ${WORKDIR}/bin/mlanevent.exe ${D}/usr/local/bin/mlanevent

    #install -d ${D}/usr/lib/firmware/cts
    #install -d ${D}/usr/lib/firmware/cts/config
    #find ${WORKDIR}/firmware/cts -maxdepth 1 -type f -exec install -m 0644 {} ${D}/usr/lib/firmware/cts/ \;
    #find ${WORKDIR}/firmware/cts/config -maxdepth 1 -type f -exec install -m 0644 {} ${D}/usr/lib/firmware/cts/config/ \;

    install -d ${D}/etc/systemd/network
    install -m 0644 ${WORKDIR}/network/22-eth0.network ${D}/etc/systemd/network/22-eth0.network

    #install -d ${D}/usr/local/logger
    #install -m 0644 ${WORKDIR}/logger/sUTILS.py ${D}/usr/local/logger/sUTILS.py
    #install -m 0755 ${WORKDIR}/logger/switchd.py ${D}/usr/local/logger/switchd.py

    #install -d ${D}/usr/local/scripts
    #install -m 0755 ${WORKDIR}/scripts/wifi_led.sh ${D}/usr/local/scripts/wifi_led.sh

    #install -d ${D}${systemd_unitdir}/system
    #install -m 0644 ${WORKDIR}/system/wifi_led.service ${D}${systemd_unitdir}/system/wifi_led.service

    #rm -rf ${D}/opt/wlan/driver/.debug
    #rm -rf ${D}/opt/wlan/driver/backup/.debug
    #rm -rf ${D}/opt/wlan/test/.debug
    install -d ${D}/opt/wlan/driver
    install -m 0644 ${WORKDIR}/driver/moal.ko ${D}/opt/wlan/driver/moal.ko
    install -m 0644 ${WORKDIR}/driver/mlan.ko ${D}/opt/wlan/driver/mlan.ko

    #mkdir -p ${D}/var/lib/dpkg/info
    #dpkg-deb -x ${WORKDIR}/wlan-proc-0.0.1.deb ${D}/
    #dpkg-deb -e ${WORKDIR}/wlan-proc-0.0.1.deb ${D}/var/lib/dpkg/info/
    #dpkg-deb -x ${WORKDIR}/deb/wlan.deb ${D}
}

#do_install:append() {
#    install -d ${D}/usr/local/mfgtool
#    install -m 0644 ${WORKDIR}/mfgtool/bridge_init.conf ${D}/usr/local/mfgtool/bridge_init.conf
#    install -m 0755 ${WORKDIR}/mfgtool/mfgbridge.conf ${D}/usr/local/mfgtool/mfgbridge
#}

FILES:${PN} += " \
    #/opt/wlan/deb/wlan.deb \
    #/opt/wlan/deb/wlan-proc-0.0.1.deb \
    #/opt/wlan/deb/wlan-proc-0.0.4.deb \
    #/opt/wlan/deb/wifi-manager_1.0.2_all.deb \
    #/opt/wlan/deb/wifi-manager_1.0.4_all.deb \
    #/opt/wlan/deb/mfgtool.tar \
    /opt/wlan/deb/* \
    /opt/wlan/driver/moal.ko \
    /opt/wlan/driver/mlan.ko \
    /usr/lib/firmware/nxp/pcie9098_wlan_v1_.bin \
    /usr/lib/firmware/nxp/pcieuart9098_combo_v1_.bin \
    /usr/lib/firmware/nxp/region_power_cfg_raw_file.bin \
    /usr/lib/firmware/nxp/txpower.bin \
    /usr/lib/firmware/nxp/txpower.bin.dtsi \
    /usr/lib/firmware/nxp/uartuart9098_bt_v1_.bin \
    /usr/lib/firmware/nxp/wifi_mod_para_.conf \
    /usr/lib/firmware/nxp/WlanCalData_ext_RD.conf \
    /etc/systemd/network/22-eth0.network \
    #/usr/lib/firmware/cts/* \
    #/usr/lib/firmware/cts/config/* \
"

#INSANE_SKIP_${PN} += "installed-vs-shipped"

#PACKAGES:remove = "${PN}-mfgtool"
#PACKAGES =. "${PN}-mfgtool"
#ALLOW_EMPTY:${PN}-mfgtool = "1"

#FILES:${PN}-mfgtool = " \
#  /usr/local/mfgtool/ \
#  /usr/local/mfgtool/* \
#"

#INSANE_SKIP:${PN}-mfgtool += "already-stripped"
#FILES:${PN}:remove = "/usr/local/mfgtool/*"
