SUMMARY = "Build-time systemd unit policy (mask/disable/enable)"
LICENSE = "CLOSED"
inherit allarch

# 네가 runtime에서 하던 목록을 그대로 반영 (확장자 정확히!)
MASK_UNITS ?= "\
  systemd-networkd-wait-online.service \
  nfs-server.service \
  proc-fs-nfsd.mount \
  ovsdb-server.service \
"

DISABLE_UNITS ?= "\
  dhcpcd.service \
  psplash-quit.service \
  weston.service \
  openvswitch.service \
  openvswitch-switch.service \
  connman.service \
  smb.service \
  nmb.service \
  avahi-daemon.service \
  avahi-daemon.socket \
  containerd.service \
  netdata.service \
  ntopng.service \
  redis.service \
"

ENABLE_UNITS ?= "\
  watchdog.service \
"

# enable 링크를 기본으로 붙일 target (필요하면 바꿔도 됨)
ENABLE_TARGET ?= "multi-user.target"

do_install() {
    install -d ${D}${sysconfdir}/systemd/system
    for u in ${MASK_UNITS}; do
        ln -sf /dev/null ${D}${sysconfdir}/systemd/system/$u
    done

    install -d ${D}${systemd_unitdir}/system-preset
    : > ${D}${systemd_unitdir}/system-preset/10-cts-enable.preset
    for u in ${ENABLE_UNITS}; do
        echo "enable $u" >> ${D}${systemd_unitdir}/system-preset/10-cts-enable.preset
    done
    : > ${D}${systemd_unitdir}/system-preset/15-cts-disable.preset
    for u in ${DISABLE_UNITS}; do
        echo "disable $u" >> ${D}${systemd_unitdir}/system-preset/15-cts-disable.preset
    done
}

FILES:${PN} += "\
  ${sysconfdir}/systemd/system/* \
  ${systemd_unitdir}/system-preset/* \
"
