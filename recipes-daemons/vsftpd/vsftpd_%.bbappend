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
# ftpcmd_dir and run as root. Handlers ship in the wlan-proc deb, which
# installs them into the same path this sets.
ftpcmd_enable=YES
ftpcmd_dir=${FTPCMD_DIR}

# Only a handler's first output line reaches the wire, so the whole of its
# output is recorded here. vsftpd only opens vsftpd_log_file (the log that
# carries every entry type) when dual_log_enable is set or xferlog_std_format
# is off; the plain xferlog takes transfer entries only and would drop these.
# Dual logging keeps the standard xferlog intact for anything already reading
# it.
dual_log_enable=YES
VSFTPD_CONF_EOF
}
