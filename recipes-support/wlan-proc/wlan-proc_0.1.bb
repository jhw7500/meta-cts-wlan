DESCRIPTION = "wlan.deb installer"
LICENSE = "CLOSED"
FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
#SRC_URI += "file://wlan.deb;unpack=false"
#SRC_URI += "file://mfgtool.tar;unpack=false"
SRC_URI += "file://install_wlan.sh"
SRC_URI += "file://wifi_install.service"
SRC_URI += " \
    file://wifi_init.service \
    file://wifi_logger.service \
    file://wifi_logger@.service \
    file://wifi_bridge@.service \
    file://wifi_roam@.service \
    file://wifi_ping@.service \
    file://wifi_arping@.service \
    file://wifi_bgscan@.service \
    file://wifi_checker@.service \
    file://wifi_capture@.service \
    file://wifi_dumb@.service \
    file://wifi_led@.service \
    file://journald-snapshot.service \
    file://journald-snapshot.timer \
    file://fake-hwclock.service \
    file://fake-hwclock.timer \
    file://fake-hwclock-save.service \
    file://switchd.service \
    file://fake-hwclock.sh \
    file://switchd.sh \
    file://print.py \
    file://usb_print.py \
"

inherit systemd

ROOTFS_POSTPROCESS_COMMAND += "setup_systemd_services; "
MASK_SERVICE = " \
		    systemd-networkd-wait-online.service \
                    nfs-server.service proc-fs-nfsd.mount \
                    ovsdb-server.service \
                    avahi-daemon.service \
                    avahi-autoipd.service \
                    psplash.service \
		"
DISABLE_SERVICE = " \
		    dhcpcd.service \
		    psplash-quit.service \
		    weston.service \
                    connman.service \
		    smb.service \
		    nmb.service \
		    openvswitch-switch.service \
		    openvswitch.service \
		    containerd.service \
		    avahi-daemon.service \
		    avahi-daemon.socket \
		    lighttpd.service \
		    nginx.service \
		    monkey.service \
		    netdata.service \
		    ntopng.service \
		    redis.sevice \
		    thttpd.service \
                    collectd.service \
		    named.service \
		    bind.service \
		    ifplugd.service \
		    systemd-resolved.service \
		    hiawatha.service \
		    netserver.service \
		  "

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
    #install -d ${D}/home/root
    #install -m 0644 ${WORKDIR}/wlan.deb ${D}/home/root/wlan.deb
    #install -m 0644 ${WORKDIR}/mfgtool.tar ${D}/home/root/mfgtool.tar

    install -d ${D}/usr/local/scripts
    install -m 0755 ${WORKDIR}/install_wlan.sh ${D}/usr/local/scripts/install_wlan.sh
    install -m 0755 ${WORKDIR}/fake-hwclock.sh ${D}/usr/local/scripts/fake-hwclock.sh
    install -m 0755 ${WORKDIR}/switchd.sh ${D}/usr/local/scripts/switchd.sh

    install -d ${D}/usr/local/logger
    install -m 0755 ${WORKDIR}/print.py ${D}/usr/local/logger/print.py
    install -m 0755 ${WORKDIR}/usb_print.py ${D}/usr/local/logger/usb_print.py

    install -d ${D}${systemd_unitdir}/system
    install -m 0644 ${WORKDIR}/*.service ${D}${systemd_unitdir}/system
    install -m 0644 ${WORKDIR}/*.timer ${D}${systemd_unitdir}/system

    #install -d ${D}${systemd_system_unitdir}
    #install -m 0644 ${WORKDIR}/wlan-install.service ${D}${systemd_system_unitdir}/wlan-install.service
    
    #install -d 0644 ${WORKKDIR}/wifi_ping@.service ${D}/etc/systemd/system/wifi_ping@.service
    #install -d 0644 ${WORKKDIR}/wifi_arping@.service ${D}/etc/systemd/system/wifi_arping@.service
    #install -d 0644 ${WORKKDIR}/wifi_bgscan@.service ${D}/etc/systemd/system/wifi_bgscan@.service
    #install -d 0644 ${WORKKDIR}/wifi_bridge@.service ${D}/etc/systemd/system/wifi_bridge@.service
    #install -d 0644 ${WORKKDIR}/wifi_capture@.service ${D}/etc/systemd/system/wifi_capture@.service
    #install -d 0644 ${WORKKDIR}/wifi_checker@.service ${D}/etc/systemd/system/wifi_checker@.service
    #install -d 0644 ${WORKKDIR}/wifi_init.service ${D}/etc/systemd/system/wifi_init.service
}

#FILES:${PN} += "/home/root/wlan.deb"
#FILES:${PN} += "/home/root/mfgtool.tar"
#FILES:${PN} += "${systemd_system_unitdir}/wlan-install.service"
FILES:${PN} += "/usr/local/scripts/install_wlan.sh"
FILES:${PN} += "/usr/local/scripts/switchd.sh"
FILES:${PN} += "/usr/local/scripts/fake-hwclock.sh"
FILES:${PN} += "/usr/local/logger/print.py"
FILES:${PN} += "/usr/local/logger/usb_print.py"
FILES:${PN} += "${systemd_system_unitdir}/*.service"
FILES:${PN} += "${systemd_system_unitdir}/*.timer"

#SYSTEMD_SERVICE:${PN} = "wlan-install.service"
SYSTEMD_SERVICE:${PN} = " \
    wifi_install.service \
    wifi_init.service \
    wifi_logger.service \
    wifi_logger@eth0.service \
    wifi_logger@mlan0.service \
    wifi_checker@eth0.service \
    wifi_checker@mlan0.service \
    wifi_led@eth0.service \
    wifi_led@mlan0.service \
    wifi_arping@mlan0.service \
    wifi_bgscan@mlan0.service \
    wifi_roam@mlan0.service \
    fake-hwclock.service \
    switchd.service \
"

SYSTEMD_AUTO_ENABLE:${PN} = "enable"

