
ROOTFS_POSTPROCESS_COMMAND += "enable_usb_getty;"

enable_usb_getty () {
    ln -sf /lib/systemd/system/serial-getty@.service \
       ${IMAGE_ROOTFS}/etc/systemd/system/getty.target.wants/serial-getty@ttyGS0.service
}

EXTRA_KERNEL_ARGS += "console=ttyGS0,115200"
IMAGE_INSTALL:append = " systemd-serialgetty"
#IMAGE_INSTALL += "firmware-imx"
IMAGE_INSTALL:remove = "sysklogd"
PACKAGE_EXCLUDE = "sysklogd"
CORE_IMAGE_EXTRA_INSTALL += "rsyslog"
CORE_IMAGE_EXTRA_INSTALL += "net-tools"
CORE_IMAGE_EXTRA_INSTALL += "iputils"
CORE_IMAGE_EXTRA_INSTALL += "dhcpcd"
CORE_IMAGE_EXTRA_INSTALL += "vsftpd"
CORE_IMAGE_EXTRA_INSTALL += "netplan"
CORE_IMAGE_EXTRA_INSTALL += "iperf3"
CORE_IMAGE_EXTRA_INSTALL += "htop"
CORE_IMAGE_EXTRA_INSTALL += "git"
CORE_IMAGE_EXTRA_INSTALL += "pciutils"
CORE_IMAGE_EXTRA_INSTALL += "wpa-supplicant"
CORE_IMAGE_EXTRA_INSTALL += "firmware-nxp-wifi"
CORE_IMAGE_EXTRA_INSTALL += "tcpdump"
CORE_IMAGE_EXTRA_INSTALL += "wireshark tshark"
CORE_IMAGE_EXTRA_INSTALL += "relayd"
CORE_IMAGE_EXTRA_INSTALL += "bridge-utils"
CORE_IMAGE_EXTRA_INSTALL += "iptables"
CORE_IMAGE_EXTRA_INSTALL += "iproute2"
CORE_IMAGE_EXTRA_INSTALL += "libgpiod"
CORE_IMAGE_EXTRA_INSTALL += "i2c-tools"
CORE_IMAGE_EXTRA_INSTALL += "jq"
CORE_IMAGE_EXTRA_INSTALL += "samba"
CORE_IMAGE_EXTRA_INSTALL += "netplan"
CORE_IMAGE_EXTRA_INSTALL += "kernel-module-nxp-wlan"
CORE_IMAGE_EXTRA_INSTALL += "nxp-wlan-sdk"
CORE_IMAGE_EXTRA_INSTALL += "curl"
CORE_IMAGE_EXTRA_INSTALL += "openvswitch"
CORE_IMAGE_EXTRA_INSTALL += "python3-m2crypto"
CORE_IMAGE_EXTRA_INSTALL += "python3-pip"
#CORE_IMAGE_EXTRA_INSTALL += "python-dev"
#CORE_IMAGE_EXTRA_INSTALL += "build-essential"
CORE_IMAGE_EXTRA_INSTALL += "swig"
CORE_IMAGE_EXTRA_INSTALL += "ebtables"
CORE_IMAGE_EXTRA_INSTALL += "wireless-tools"
#CORE_IMAGE_EXTRA_INSTALL += "firmware-imx"
CORE_IMAGE_EXTRA_INSTALL += "nxp-wlan-sdk"
CORE_IMAGE_EXTRA_INSTALL += "lsof"
CORE_IMAGE_EXTRA_INSTALL += "nodejs"
CORE_IMAGE_EXTRA_INSTALL += "python3-scapy"
#CORE_IMAGE_EXTRA_INSTALL += "wireless-regdb"
#CORE_IMAGE_EXTRA_INSTALL += "wireless-regdb-native"
CORE_IMAGE_EXTRA_INSTALL += "tree"
CORE_IMAGE_EXTRA_INSTALL += "nmap"
CORE_IMAGE_EXTRA_INSTALL += "nmon"
CORE_IMAGE_EXTRA_INSTALL += "psutils"
CORE_IMAGE_EXTRA_INSTALL += "kernel-module-dpdk-extras"
CORE_IMAGE_EXTRA_INSTALL += "dpdk"
CORE_IMAGE_EXTRA_INSTALL += "kernel-tools"
CORE_IMAGE_EXTRA_INSTALL += "kernel-selftest"
CORE_IMAGE_EXTRA_INSTALL += "cpufrequtils"
CORE_IMAGE_EXTRA_INSTALL += "cpulimit"
CORE_IMAGE_EXTRA_INSTALL += "cpupower"
CORE_IMAGE_EXTRA_INSTALL += "meson"
CORE_IMAGE_EXTRA_INSTALL += "hexedit"
CORE_IMAGE_EXTRA_INSTALL += "json-c"
CORE_IMAGE_EXTRA_INSTALL += "jsoncpp"
CORE_IMAGE_EXTRA_INSTALL += "frame"
#CORE_IMAGE_EXTRA_INSTALL += "kernel-module-emlog"
CORE_IMAGE_EXTRA_INSTALL += "kexec-tools"
CORE_IMAGE_EXTRA_INSTALL += "fping"
CORE_IMAGE_EXTRA_INSTALL += "libnl"
CORE_IMAGE_EXTRA_INSTALL += "tzdata"
CORE_IMAGE_EXTRA_INSTALL += "logwatch"
CORE_IMAGE_EXTRA_INSTALL += "watchdog"
CORE_IMAGE_EXTRA_INSTALL += "watchdog-config"
CORE_IMAGE_EXTRA_INSTALL += "sysdig"
CORE_IMAGE_EXTRA_INSTALL += "sysfsutils"
#CORE_IMAGE_EXTRA_INSTALL += "sysprof"
CORE_IMAGE_EXTRA_INSTALL += "sysstat"
CORE_IMAGE_EXTRA_INSTALL += "sysbench"
CORE_IMAGE_EXTRA_INSTALL += "vim"
CORE_IMAGE_EXTRA_INSTALL += "python3-pyroute2"
CORE_IMAGE_EXTRA_INSTALL += "gawk"
CORE_IMAGE_EXTRA_INSTALL += "f2fs-tools"
CORE_IMAGE_EXTRA_INSTALL += "dhcp-relay"
CORE_IMAGE_EXTRA_INSTALL += "hostapd"
CORE_IMAGE_EXTRA_INSTALL += "dos2unix"
CORE_IMAGE_EXTRA_INSTALL += "nftables"
CORE_IMAGE_EXTRA_INSTALL += "libnftnl"
CORE_IMAGE_EXTRA_INSTALL += "bpftrace"
CORE_IMAGE_EXTRA_INSTALL += "bpftool"
CORE_IMAGE_EXTRA_INSTALL += "pahole"
CORE_IMAGE_EXTRA_INSTALL += "inotify-tools"
CORE_IMAGE_EXTRA_INSTALL += "libpcap libpcap-dev"
CORE_IMAGE_EXTRA_INSTALL += "avahi-daemon avahi-utils avahi-autoipd libavahi-client"
CORE_IMAGE_EXTRA_INSTALL += "ipcalc"
CORE_IMAGE_EXTRA_INSTALL += "networkd-dispatcher"
CORE_IMAGE_EXTRA_INSTALL += "dtc"
CORE_IMAGE_EXTRA_INSTALL += "gunicorn"
CORE_IMAGE_EXTRA_INSTALL += " \
    python3-aioredis python3-async-timeout python3-attrs python3-bcrypt \
    python3-certifi python3-cffi python3-charset-normalizer python3-click \
    python3-colorama python3-cryptography python3-et-xmlfile python3-future \
    python3-h11 python3-idna python3-ifaddr python3-iniconfig python3-iso8601 \
    python3-mypy-extensions python3-netifaces python3-numpy python3-openpyxl \
    python3-packaging python3-paho-mqtt python3-pandas python3-paramiko \
    python3-pathspec python3-pefile python3-pillow python3-platformdirs \
    python3-pluggy psutils python3-pycparser python3-pydantic python3-pip \
    python3-pymodbus python3-pynacl python3-pysocks python3-pytest \
    python3-dateutil python3-dotenv python3-pytz python3-pyyaml python3-redis \
    python3-requests python3-scapy python3-pyserial python3-setuptools \
    python3-six python3-sortedcontainers python3-typing-extensions \
    python3-urllib3 python3-websocket-client python3-zeroconf \
    python3-apiflask python3-flask python3-flask-cors python3-flask-socketio \
    python3-evdev \
"

CORE_IMAGE_EXTRA_INSTALL += "cts-rootfs"
CORE_IMAGE_EXTRA_INSTALL += "wlan-proc"
CORE_IMAGE_EXTRA_INSTALL += "systemd-preset"

DEMO_FEATURES += "web-ui"

#IMAGE_INSTALL:remove = "spidev-test"
TOOLCHAIN_HOST_TASK:append = "nativesdk-glibc"

do_rootfs[depends] += "systemd-systemctl-native:do_populate_sysroot"
SYSTEMCTL_NATIVE ?= "${STAGING_BINDIR_NATIVE}/systemctl"

DISABLE_UNITS ?= "\
  dhcpcd.service psplash-quit.service weston.service \
  openvswitch.service openvswitch-switch.service connman.service \
  smb.service nmb.service avahi-daemon.socket avahi-daemon.service \
  containerd.service nfs-server.service proc-fs-nfsd.mount \
  systemd-networkd-wait-online.service ovsdb-server.service \
"

ROOTFS_POSTPROCESS_COMMAND += "cts_units_wants_cleanup; drop_sysv_links; mask_sysv_generated_units; run_preset_all;"

cts_units_wants_cleanup() {
    # 모든 target의 wants/requires 링크 제거
    for u in ${DISABLE_UNITS}; do
        find ${IMAGE_ROOTFS}/etc/systemd/system -type d \( -name "*.wants" -o -name "*.requires" \) -exec rm -f {}/$u \; 2>/dev/null || true
        rm -f ${IMAGE_ROOTFS}/etc/systemd/system/*/$u 2>/dev/null || true
    done
    # avahi 전용 잔여 링크 제거(보강)
    find ${IMAGE_ROOTFS}/etc/systemd/system -type l -name 'avahi-daemon.*' -delete 2>/dev/null || true
}

# SysV로 올라오는 서비스 목록(필요 시 추가)
SYSV_UNITS_DROP ?= "samba openvswitch-switch"

drop_sysv_links() {
    for name in ${SYSV_UNITS_DROP}; do
        for d in ${IMAGE_ROOTFS}/etc/rc*.d; do
            [ -d "$d" ] || continue
            rm -f "$d"/*${name}* 2>/dev/null || true
        done
        # init.d 자체를 비활성화하고 싶으면 아래 사용
        # mv ${IMAGE_ROOTFS}/etc/init.d/${name} ${IMAGE_ROOTFS}/etc/init.d/${name}.disabled 2>/dev/null || true
    done
}

# generator가 만든 유닛을 완전히 차단(마스크)
mask_sysv_generated_units() {
    install -d ${IMAGE_ROOTFS}/etc/systemd/system
    for name in ${SYSV_UNITS_DROP}; do
        ln -sf /dev/null ${IMAGE_ROOTFS}/etc/systemd/system/${name}.service
    done
}

run_preset_all() {
    if [ -x "${SYSTEMCTL_NATIVE}" ]; then
        ${SYSTEMCTL_NATIVE} --root=${IMAGE_ROOTFS} preset-all --preset-mode=full || true
    fi
}
