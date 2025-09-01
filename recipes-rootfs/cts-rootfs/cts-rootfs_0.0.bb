
DESCRIPTION = "cts-rootfs installer"
LICENSE = "CLOSED"
LIC_FILES_CHKSUM = ""
RDEPENDS:${PN} += "bash libnl libnl-genl bluez5 libpcap"
FILESEXTRAPATHS:prepend = "${THISDIR}/files:"
#INSANE_SKIP:${PN} += "already-stripped"
#INSANE_SKIP:${PN} += "buildpaths"
#INSANE_SKIP:${PN} += "file-rdeps"

SRC_URI = " \
           file://conf/bridge_init.conf \
	   file://firmware/nxp/pcie9098_wlan_v1_.bin \
           file://firmware/nxp/pcieuart9098_combo_v1_.bin \
           file://firmware/nxp/region_power_cfg_raw_file.bin \
           file://firmware/nxp/txpower.bin \
           file://firmware/nxp/txpower.bin.dtsi \
           file://firmware/nxp/uartuart9098_bt_v1_.bin \
           file://firmware/nxp/wifi_mod_para_.conf \
           file://firmware/nxp/WlanCalData_ext_RD.conf \
           file://bin/iw_new \
           file://bin/mlanutl \
           file://bin/mlan2040coex \
           file://bin/mlanconfig \
           file://bin/mlanevent.exe \
           file://bin/mfgbridge \
           file://network/22-eth0.network \
           "

SRC_URI += "file://deb/wlan.deb;unpack=false"
SRC_URI += "file://deb/wlan-proc-0.0.1.deb;unpack=false"
SRC_URI += "file://deb/wifi-manager_1.0.2_all.deb;unpack=false"

do_install () {
    echo "DEBUG: checking contents of ${WORKDIR}"
    ls -al ${WORKDIR}

    install -d ${D}/home/root
    install -m 0755 ${WORKDIR}/conf/bridge_init.conf ${D}/home/root/bridge_init.conf

    install -d ${D}/opt/wlan/deb
    install -m 0755 ${WORKDIR}/deb/wlan.deb ${D}/opt/wlan/deb/wlan.deb
    install -m 0755 ${WORKDIR}/deb/wlan-proc-0.0.1.deb ${D}/opt/wlan/deb/wlan-proc-0.0.1.deb
    install -m 0755 ${WORKDIR}/deb/wifi-manager_1.0.2_all.deb ${D}/opt/wlan/deb/wifi-manager_1.0.2_all.deb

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

    install -d ${D}/usr/local/bin
    install -m 0755 ${WORKDIR}/bin/iw_new ${D}/usr/local/bin/iw_new
    install -m 0755 ${WORKDIR}/bin/mlanutl ${D}/usr/local/bin/mlanutl
    install -m 0755 ${WORKDIR}/bin/mlan2040coex ${D}/usr/local/bin/mlan2040coex
    install -m 0755 ${WORKDIR}/bin/mlanconfig ${D}/usr/local/bin/mlanconfig
    install -m 0755 ${WORKDIR}/bin/mlanevent.exe ${D}/usr/local/bin/mlanevent
    install -m 0755 ${WORKDIR}/bin/mfgbridge ${D}/usr/local/bin/mfgbridge

    install -d ${D}/etc/systemd/network
    install -m 0755 ${WORKDIR}/network/22-eth0.network ${D}/etc/systemd/network/22-eth0.network

    #install -d ${D}/usr/local/scripts
    #install -m 0755 ${WORKDIR}/scripts/wifi_led.sh ${D}/usr/local/scripts/wifi_led.sh

    #install -d ${D}${systemd_unitdir}/system
    #install -m 0644 ${WORKDIR}/system/wifi_led.service ${D}${systemd_unitdir}/system/wifi_led.service

    #rm -rf ${D}/opt/wlan/driver/.debug
    #rm -rf ${D}/opt/wlan/driver/backup/.debug
    #rm -rf ${D}/opt/wlan/test/.debug
    #install -d ${D}/opt/wlan/driver
    #install -m 0755 ${WORKDIR}/moal.ko ${D}/opt/wlan/driver/moal.ko
    #install -m 0755 ${WORKDIR}/mlan.ko ${D}/opt/wlan/driver/mlan.ko

    #mkdir -p ${D}/var/lib/dpkg/info
    #dpkg-deb -x ${WORKDIR}/wlan-proc-0.0.1.deb ${D}/
    #dpkg-deb -e ${WORKDIR}/wlan-proc-0.0.1.deb ${D}/var/lib/dpkg/info/
}

FILES:${PN} += " \
    /opt/wlan/deb/wlan.deb \
    /opt/wlan/deb/wlan-proc-0.0.1.deb \
    /opt/wlan/deb/wifi-manager_1.0.2_all.deb \
    /home/root/bridge_init.conf \
    /usr/lib/firmware/nxp/pcie9098_wlan_v1_.bin \
    /usr/lib/firmware/nxp/pcieuart9098_combo_v1_.bin \
    /usr/lib/firmware/nxp/region_power_cfg_raw_file.bin \
    /usr/lib/firmware/nxp/txpower.bin \
    /usr/lib/firmware/nxp/txpower.bin.dtsi \
    /usr/lib/firmware/nxp/uartuart9098_bt_v1_.bin \
    /usr/lib/firmware/nxp/wifi_mod_para_.conf \
    /usr/lib/firmware/nxp/WlanCalData_ext_RD.conf \
    /usr/local/bin/iw_new \
    /usr/local/bin/mlanutl \
    /usr/local/bin/mlan2040coex \
    /usr/local/bin/mlanconfig \
    /usr/local/bin/mlanevent \
    /usr/local/bin/mfgbridge \
    /etc/systemd/network/22-eth0.network \
"

#INSANE_SKIP_${PN} += "installed-vs-shipped"

