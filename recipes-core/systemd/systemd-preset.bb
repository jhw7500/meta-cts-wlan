SUMMARY = "Build-time systemd unit policy (mask/disable/enable)"
LICENSE = "CLOSED"
inherit allarch

# mask: /dev/null 심볼릭 링크 → 절대 시작 불가
MASK_UNITS ?= "\
  systemd-networkd-wait-online.service \
  nfs-server.service \
  proc-fs-nfsd.mount \
  ovsdb-server.service \
"

# disable: preset으로 disable + mask 처리 → 부팅 시 자동시작 방지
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
  collectd.service \
  lldpd.service \
  named.service \
  iwd.service \
  firmwared.service \
  rpcbind.service \
  rpcbind.socket \
  netserver.service \
  atd.service \
"

# enable: preset으로 enable (preset-all 실행 시 적용)
ENABLE_UNITS ?= "\
  watchdog.service \
  serial-getty@ttyGS0.service \
"

# enable + 부팅 시 즉시 시작: target wants 심볼릭 링크 생성
ENABLE_START_UNITS ?= "\
  serial-getty@ttyGS0.service \
"

# enable 링크를 기본으로 붙일 target
ENABLE_TARGET ?= "multi-user.target"

# 서비스 유닛 → 실제 유닛 파일 경로 매핑
# serial-getty@.service 같은 템플릿은 별도 경로
UNIT_PATH ?= "${systemd_unitdir}/system"

do_install() {
    install -d ${D}${sysconfdir}/systemd/system

    # mask: /dev/null 링크
    for u in ${MASK_UNITS}; do
        ln -sf /dev/null ${D}${sysconfdir}/systemd/system/$u
    done

    # disable: mask 처리 (부팅 시 확실히 차단)
    for u in ${DISABLE_UNITS}; do
        ln -sf /dev/null ${D}${sysconfdir}/systemd/system/$u
    done

    # preset 파일 생성
    install -d ${D}${systemd_unitdir}/system-preset
    : > ${D}${systemd_unitdir}/system-preset/10-cts-enable.preset
    for u in ${ENABLE_UNITS}; do
        echo "enable $u" >> ${D}${systemd_unitdir}/system-preset/10-cts-enable.preset
    done
    : > ${D}${systemd_unitdir}/system-preset/15-cts-disable.preset
    for u in ${DISABLE_UNITS}; do
        echo "disable $u" >> ${D}${systemd_unitdir}/system-preset/15-cts-disable.preset
    done

    # enable + start: target.wants 심볼릭 링크 생성
    install -d ${D}${sysconfdir}/systemd/system/${ENABLE_TARGET}.wants
    for u in ${ENABLE_START_UNITS}; do
        # 템플릿 인스턴스 (예: serial-getty@ttyGS0.service → serial-getty@.service)
        template=$(echo $u | sed 's/@[^.]*\./@./')
        ln -sf ${UNIT_PATH}/$template \
            ${D}${sysconfdir}/systemd/system/${ENABLE_TARGET}.wants/$u
    done
}

FILES:${PN} += "\
  ${sysconfdir}/systemd/system/* \
  ${systemd_unitdir}/system-preset/* \
"
