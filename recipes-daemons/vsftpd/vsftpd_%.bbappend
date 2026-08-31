# Dispatch FTP verbs vsftpd does not implement to same-named executables in
# FTPCMD_DIR, so that "quote rst" / "quote ifcup eth0" work over the control
# connection. See the patch header for the design and the guards it applies.
#
# Note this makes vsftpd's privileged parent keep its privileges for the life
# of a session (as session_support=YES already does), because the handlers have
# to run as root and outside the chroot() jail the session is confined to.

FILESEXTRAPATHS:prepend := "${THISDIR}/vsftpd:"

SRC_URI += "file://0001-vsftpd-external-command-dispatch.patch"

do_install:append() {
    cat >> ${D}${sysconfdir}/vsftpd.conf <<VSFTPD_CONF_EOF

# Unimplemented FTP verbs are looked up as same-named executables in
# ftpcmd_dir and run as root. Handlers ship in the ftpcmd-handlers recipe.
ftpcmd_enable=YES
ftpcmd_dir=${FTPCMD_DIR}
VSFTPD_CONF_EOF
}
