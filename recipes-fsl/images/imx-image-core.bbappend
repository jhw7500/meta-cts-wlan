
ROOTFS_POSTPROCESS_COMMAND += "enable_usb_getty;"
SYSTEMD_DEFAULT_TARGET = "multi-user.target"
enable_usb_getty () {
    ln -sf /lib/systemd/system/serial-getty@.service \
       ${IMAGE_ROOTFS}/etc/systemd/system/getty.target.wants/serial-getty@ttyGS0.service
}

EXTRA_KERNEL_ARGS += "console=ttyGS0,115200"
PACKAGECONFIG:append:pn-net-snmp = " agent "

IMAGE_INSTALL:remove = "packagegroup-fsl-gstreamer1.0 packagegroup-fsl-gstreamer1.0-full"

IMAGE_INSTALL:append = " sudo"
IMAGE_INSTALL:append = " systemd-serialgetty"
IMAGE_INSTALL:append = " net-snmp-server-snmpd"
IMAGE_INSTALL:append = " net-snmp-server"
IMAGE_INSTALL:append = " iproute2-tc"
IMAGE_INSTALL:append = " iproute2-ss"
# 이미지 소유 LED 진단 도구의 Python 표준 모듈과 ping 런타임.
IMAGE_INSTALL:append = " python3-core python3-fcntl python3-io python3-json iputils-ping"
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
#CORE_IMAGE_EXTRA_INSTALL += "sysdig"    # llvm-objcopy 빌드 에러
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
#CORE_IMAGE_EXTRA_INSTALL += "bpftrace"  # llvm-objcopy 빌드 에러
#CORE_IMAGE_EXTRA_INSTALL += "bpftool"   # bpftrace 의존
#CORE_IMAGE_EXTRA_INSTALL += "pahole"    # bpftrace 의존
CORE_IMAGE_EXTRA_INSTALL += "audit"
CORE_IMAGE_EXTRA_INSTALL += "inotify-tools"
CORE_IMAGE_EXTRA_INSTALL += "libpcap libpcap-dev"
#CORE_IMAGE_EXTRA_INSTALL += "avahi-daemon avahi-utils avahi-autoipd libavahi-client"
CORE_IMAGE_EXTRA_INSTALL += "ipcalc"
CORE_IMAGE_EXTRA_INSTALL += "networkd-dispatcher"
CORE_IMAGE_EXTRA_INSTALL += "dtc"
CORE_IMAGE_EXTRA_INSTALL += "gunicorn"
CORE_IMAGE_EXTRA_INSTALL += "python3-matplotlib"
CORE_IMAGE_EXTRA_INSTALL += "python3-gpiod"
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
CORE_IMAGE_EXTRA_INSTALL += "factory-reset-listener"

CORE_IMAGE_EXTRA_INSTALL += "net-persistent-mac"
CORE_IMAGE_EXTRA_INSTALL += "net-snmp"
CORE_IMAGE_EXTRA_INSTALL += "netcat"
CORE_IMAGE_EXTRA_INSTALL += "netcf"
#CORE_IMAGE_EXTRA_INSTALL += "netdata"
CORE_IMAGE_EXTRA_INSTALL += "netns"
CORE_IMAGE_EXTRA_INSTALL += "netperf"
CORE_IMAGE_EXTRA_INSTALL += "netsniff-ng"
CORE_IMAGE_EXTRA_INSTALL += "iptraf-ng"
CORE_IMAGE_EXTRA_INSTALL += "ipvsadm"
CORE_IMAGE_EXTRA_INSTALL += "ipset"
CORE_IMAGE_EXTRA_INSTALL += "ipmitool"
CORE_IMAGE_EXTRA_INSTALL += "ippool"
CORE_IMAGE_EXTRA_INSTALL += "traceroute"
CORE_IMAGE_EXTRA_INSTALL += "wget"
CORE_IMAGE_EXTRA_INSTALL += "ntopng"
CORE_IMAGE_EXTRA_INSTALL += "atop"
CORE_IMAGE_EXTRA_INSTALL += "mtr"
CORE_IMAGE_EXTRA_INSTALL += "lldpd"
CORE_IMAGE_EXTRA_INSTALL += "vlan"
CORE_IMAGE_EXTRA_INSTALL += "vnstat"
CORE_IMAGE_EXTRA_INSTALL += "bmon"
CORE_IMAGE_EXTRA_INSTALL += "collectd"
CORE_IMAGE_EXTRA_INSTALL += "iftop"
CORE_IMAGE_EXTRA_INSTALL += "ifupdown"
CORE_IMAGE_EXTRA_INSTALL += "ifplugd"
CORE_IMAGE_EXTRA_INSTALL += "ifenslave"
#CORE_IMAGE_EXTRA_INSTALL += "docker-moby"
CORE_IMAGE_EXTRA_INSTALL += "bind"
CORE_IMAGE_EXTRA_INSTALL += "iotop"
CORE_IMAGE_EXTRA_INSTALL += "iwd"
CORE_IMAGE_EXTRA_INSTALL += "smartmontools"
CORE_IMAGE_EXTRA_INSTALL += "fio"
CORE_IMAGE_EXTRA_INSTALL += "rsync"
CORE_IMAGE_EXTRA_INSTALL += "libpcre2"
#CORE_IMAGE_EXTRA_INSTALL += "cockpit"
#CORE_IMAGE_EXTRA_INSTALL += "webmin"
#IMAGE_INSTALL:remove = " connman connman-client iwd "
#CORE_IMAGE_EXTRA_INSTALL += "networkmanager"
#CORE_IMAGE_EXTRA_INSTALL += "packagegroup-meta-networking"
#CORE_IMAGE_EXTRA_INSTALL += "packagegroup-fsl-network"

#CORE_IMAGE_EXTRA_INSTALL += "packagegroup-meta-webserver"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-status"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-smart-status"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-system-status"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-software"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-sshd"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-tcpwrappers"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-webminlog"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-logrotate"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-syslog"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-acl"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-filemin"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-net"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-package-updates"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-shell"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-syslog"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-time"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-xinetd"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-inetd"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-init"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-inittab"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-backup-config"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-cron"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-mount"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-samba"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-tunnel"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-bandwidth"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-mon"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-updown"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-custom"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-usermin"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-man"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-webmin"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-passwd"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-change-user"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-module-webmincron"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-theme-authentic-theme"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-theme-blue-theme"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-theme-gray-theme"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-dbg"
#CORE_IMAGE_EXTRA_INSTALL += "webmin-dev"

#CORE_IMAGE_EXTRA_INSTALL += "lib-perl"
CORE_IMAGE_EXTRA_INSTALL += "perl"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-b"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-base"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-bytes"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-constant"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-digest"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-digest-base"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-digest-md5"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-digest-sha"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-encode"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-encode--pm"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-encode-encoder"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-encode-alias"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-encode-config"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-encode-configlocal-pm"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-encode-encoding"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-encode-mime-name"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-exporter"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-filehandle"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-integer"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-lib"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-mime-base64"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-parent"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-storable"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-term-ansicolor"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-tie-handle"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-tie-stdhandle"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-time-hires"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-time-piece"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-time-seconds"
CORE_IMAGE_EXTRA_INSTALL += "perl-module-perlio"

CORE_IMAGE_EXTRA_INSTALL += "sshpass"
CORE_IMAGE_EXTRA_INSTALL += "mdio-netlink"
CORE_IMAGE_EXTRA_INSTALL += "mdio-tools"
CORE_IMAGE_EXTRA_INSTALL += "devmem2"
CORE_IMAGE_EXTRA_INSTALL += "phytool"
CORE_IMAGE_EXTRA_INSTALL += "trace-cmd"
CORE_IMAGE_EXTRA_INSTALL += "rt-tests"
CORE_IMAGE_EXTRA_INSTALL += "nginx"
CORE_IMAGE_EXTRA_INSTALL += "stress-ng"
#DEMO_FEATURES += "web-ui"

#IMAGE_INSTALL:remove = "spidev-test"
TOOLCHAIN_HOST_TASK:append = " nativesdk-glibc"


# 오프라인 preset 집행을 위한 래퍼 준비
do_rootfs[depends] += "systemd-systemctl-native:do_populate_sysroot"

# 가장 마지막에 실행되도록 append 형태 권장
ROOTFS_POSTPROCESS_COMMAND:append = " ; apply_systemd_presets "

# ★ 쉘 함수 — 파이썬 확장 없이 경로 상수 사용 (안정)
apply_systemd_presets() {
    # systemd 배포에서만 동작
    if ${@bb.utils.contains('DISTRO_FEATURES','systemd','true','false',d)}; then
        helper="${STAGING_BINDIR_NATIVE}/systemd-systemctl"
        if [ -x "$helper" ]; then
            bbnote "apply_systemd_presets: using $helper"
            # systemd 버전별 호환: 신형 옵션 실패 시 구문으로 폴백
            "$helper" --root="${IMAGE_ROOTFS}" --preset-mode=full preset-all || \
            "$helper" --root="${IMAGE_ROOTFS}" preset-all || \
            bbwarn "apply_systemd_presets: preset-all returned non-zero (ignored)"
        else
            bbwarn "apply_systemd_presets: helper not found at $helper"
        fi
    fi
}

# ── SysV init.d 잔재 제거 (systemd-sysv-generator 경고 억제) ──
ROOTFS_POSTPROCESS_COMMAND:append = " ; cleanup_sysv_initscripts "

cleanup_sysv_initscripts() {
    INITD="${IMAGE_ROOTFS}/etc/init.d"
    if [ -d "$INITD" ]; then
        for f in \
            save-rtc.sh umountnfs.sh umountfs sendsigs halt reboot single rc.local \
            ippoold bind sshd ifplugd netperf redis-server ipvsadm \
            net-persistent-mac samba samba.disabled \
        ; do
            rm -f "$INITD/$f"
        done
        rmdir "$INITD" 2>/dev/null || true
    fi
}

# ─────────────────────────────────────────────────────────────────────────
# 상위 툴 FTP 계정
#
# 상위 툴이 유선(eth0)으로 FTP 접속해 quote 명령(rst / ifcup / ifcdown)을
# 보낼 때 쓰는 계정이다. vsftpd 설정이 local_enable=YES / anonymous_enable=NO /
# chroot_local_user=YES 이므로 uid>=1000 일반 계정에 /etc/shells 에 등재된
# 로그인 쉘과 홈 디렉터리가 필요하다.
#
# 계정을 이미지가 소유하는 이유: vsftpd 패키지가 /etc/vsftpd.user_list 와
# /etc/vsftpd.ftpusers 를 conffile 아닌 채로 배포해 재설치 때마다 덮어쓴다.
# 계정만 다른 패키지가 만들면 거부목록이 되살아나 계정이 있는데도 로그인이
# 막히는 설치 순서 의존이 생긴다.
# ─────────────────────────────────────────────────────────────────────────
inherit extrausers

# 계정 이름과 비밀번호는 이 저장소에 두지 않는다. conf/local.conf 처럼 추적되지
# 않는 로컬 설정에서 넣는다(README IV 절). 값이 없으면 이 이미지 레시피만
# 건너뛰므로 u-boot, 커널 같은 다른 레시피의 빌드에는 영향이 없다.
CTS_FTP_USER ?= ""
CTS_FTP_PASSWORD ?= ""

python () {
    for var in ("CTS_FTP_USER", "CTS_FTP_PASSWORD"):
        value = d.getVar(var)
        if not value:
            raise bb.parse.SkipRecipe("%s 가 비어 있다. conf/local.conf 에 설정해야 한다" % var)
        if "'" in value:
            raise bb.parse.SkipRecipe("%s 에는 작은따옴표를 쓸 수 없다" % var)
}

EXTRA_USERS_PARAMS = "useradd -m -d /home/${CTS_FTP_USER} -s /bin/sh ${CTS_FTP_USER};"

# 비밀번호는 EXTRA_USERS_PARAMS 를 거치지 않고 여기서 넣는다. extrausers 의
# useradd 는 eval 을 통과하므로 crypt 해시의 '$' 가 확장되어 망가진다.
# chpasswd 가 SHA-512 로 해싱하므로 이미지의 /etc/shadow 에는 평문이 남지 않는다.
ROOTFS_POSTPROCESS_COMMAND:append = " ; set_ftp_account_password "

set_ftp_account_password() {
    # 순서가 어긋나 useradd 가 아직 안 돌았으면 비밀번호 없는 계정이 조용히
    # 남으므로, 그 경우 빌드를 세운다.
    if ! grep -q '^${CTS_FTP_USER}:' ${IMAGE_ROOTFS}/etc/passwd; then
        bbfatal "FTP 계정이 없다 - extrausers 의 useradd 가 먼저 실행되지 않았다"
    fi
    printf '%s:%s\n' '${CTS_FTP_USER}' '${CTS_FTP_PASSWORD}' | chpasswd -R ${IMAGE_ROOTFS} -c SHA512
}

# wlan-proc / wlan-package 업데이트와 독립적인 이미지 소유 진단 도구.
# 이미지 레시피는 fetch/unpack을 실행하지 않으므로 레이어 원본을 직접 설치한다.
CTS_LED_TEST_SCRIPT := "${THISDIR}/files/rtl8211f_led_board.py"
CTS_LED_TEST_README := "${THISDIR}/files/README.rtl8211f-led-board.md"
do_rootfs[file-checksums] += "${CTS_LED_TEST_SCRIPT}:True ${CTS_LED_TEST_README}:True"
ROOTFS_POSTPROCESS_COMMAND:append = " ; install_cts_led_test; "

install_cts_led_test() {
    install -d "${IMAGE_ROOTFS}/opt/wlan/tests"
    install -m 0755 "${CTS_LED_TEST_SCRIPT}" "${IMAGE_ROOTFS}/opt/wlan/tests/cts-led-test"
    install -m 0644 "${CTS_LED_TEST_README}" "${IMAGE_ROOTFS}/opt/wlan/tests/README.cts-led-test.md"
}
