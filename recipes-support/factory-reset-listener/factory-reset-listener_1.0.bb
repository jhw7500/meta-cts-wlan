SUMMARY = "Factory Reset Listener (long-press KEY_PROG1 -> factory_reset.sh)"
DESCRIPTION = "Listens on /dev/input/eventX for the KEY_PROG1 press event \
emitted by the cts-longpress-button kernel driver when the button is held \
for 10s or more, and runs /usr/local/scripts/factory_reset.sh in background. \
Short-press reset is handled entirely by the kernel driver."

LICENSE = "CLOSED"

FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI = " \
    file://factory-reset-listener.c \
    file://factory-reset-listener.service \
"

S = "${WORKDIR}"

inherit systemd

do_compile() {
    ${CC} ${CFLAGS} ${LDFLAGS} \
        -o factory-reset-listener \
        ${WORKDIR}/factory-reset-listener.c
}

do_install() {
    install -d ${D}${sbindir}
    install -m 0755 factory-reset-listener ${D}${sbindir}/factory-reset-listener

    install -d ${D}${systemd_unitdir}/system
    install -m 0644 ${WORKDIR}/factory-reset-listener.service \
        ${D}${systemd_unitdir}/system/factory-reset-listener.service
}

FILES:${PN} += " \
    ${sbindir}/factory-reset-listener \
    ${systemd_unitdir}/system/factory-reset-listener.service \
"

SYSTEMD_SERVICE:${PN} = "factory-reset-listener.service"
SYSTEMD_AUTO_ENABLE:${PN} = "enable"
