SUMMARY = "FTP quote command handlers for vsftpd's ftpcmd_dir dispatch"
DESCRIPTION = "Executables run by the patched vsftpd when a client sends an \
FTP verb vsftpd does not implement itself. The verb is lowercased and looked \
up by that name in FTPCMD_DIR, so a client sending rst runs the rst handler \
and a client sending ifcup eth0 runs the ifcup handler with argv[1] set to \
eth0. Handlers run as root and outside the session chroot() jail, so they \
must validate their own arguments. They also run inside vsftpd's private PID \
namespace, which the kernel tears down when the FTP session ends, so a \
handler must do its work synchronously - backgrounded work is SIGKILLed \
before it runs. Work that has to outlive the session belongs to systemd (see \
the rst handler). vsftpd REDACTED_PUBLIC_EXPORTes FTPCMD_LOCAL_ADDR and FTPCMD_REMOTE_ADDR so a \
handler can tell which interface is carrying the session; ifcdown uses that to \
refuse to cut its own control connection. ifcup and ifcdown default to mlan0 \
when no interface is given."

LICENSE = "CLOSED"

FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI = " \
    file://rst \
    file://ifcup \
    file://ifcdown \
"

S = "${WORKDIR}"

# vsftpd refuses to run a handler unless both the handler and FTPCMD_DIR are
# owned by root and are not group or world writable, so 0755 root:root here is
# not cosmetic.
do_install() {
    install -d ${D}${FTPCMD_DIR}
    install -m 0755 ${WORKDIR}/rst     ${D}${FTPCMD_DIR}/rst
    install -m 0755 ${WORKDIR}/ifcup   ${D}${FTPCMD_DIR}/ifcup
    install -m 0755 ${WORKDIR}/ifcdown ${D}${FTPCMD_DIR}/ifcdown
}

# FTPCMD_DIR sits under /opt, which no other recipe in this image populates.
FILES:${PN} = "/opt"

# systemd: rst 핸들러가 systemctl로 reboot을 요청한다.
RDEPENDS:${PN} = "vsftpd iproute2 systemd"
