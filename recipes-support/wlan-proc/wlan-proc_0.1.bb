DESCRIPTION = "wlan.deb installer"
LICENSE = "CLOSED"
FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
SRC_URI += "file://wlan.deb;unpack=false"
SRC_URI += "file://install_wlan.sh"
SRC_URI += "file://wlan-install.service"

inherit systemd

ROOTFS_POSTPROCESS_COMMAND += "setup_systemd_services; "
MASK_SERVICE = "systemd-networkd-wait-online.service nfs-server.service proc-fs-nfsd.mount ovsdb-server.service"
DISABLE_SERVICE = "dhcpcd.service psplash-quit.service weston.service connman.service smb.service nmb.service openvswitch-switch.service avahi-daemon.service avahi-daemon.socket"

setup_systemd_services() {
    # 마스킹할 서비스
    for svc in $MASK_SERVICE; do
        ln -sf /dev/null ${IMAGE_ROOTFS}/etc/systemd/system/$svc
    done

    # disable할 서비스
    for svc in $DISABLE_SERVICE; do
        rm -f ${IMAGE_ROOTFS}/etc/systemd/system/multi-user.target.wants/$svc
        #rm -f ${IMAGE_ROOTFS}/etc/systemd/system/graphical.target.wants/$svc
    done

    rm -f ${IMAGE_ROOTFS}/etc/systemd/system/dbus-org.freedesktop.nmb.service
    rm -f ${IMAGE_ROOTFS}/etc/systemd/system/dbus-org.freedesktop.smb.service
}

do_install() {
    install -d ${D}/home/root
    install -m 0644 ${WORKDIR}/wlan.deb ${D}/home/root/wlan.deb

    install -d ${D}/usr/local/scripts
    install -m 0755 ${WORKDIR}/install_wlan.sh ${D}/usr/local/scripts/install_wlan.sh

    install -d ${D}${systemd_system_unitdir}
    install -m 0644 ${WORKDIR}/wlan-install.service ${D}${systemd_system_unitdir}/wlan-install.service
}

FILES:${PN} += "/home/root/wlan.deb"
FILES:${PN} += "/usr/local/scripts/install_wlan.sh"
FILES:${PN} += "${systemd_system_unitdir}/wlan-install.service"

SYSTEMD_SERVICE:${PN} = "wlan-install.service"
SYSTEMD_AUTO_ENABLE:${PN} = "enable"

