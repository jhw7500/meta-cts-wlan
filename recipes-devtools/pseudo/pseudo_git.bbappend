FILESEXTRAPATHS:prepend := "${THISDIR}/pseudo:"

# Ubuntu's CVE-2025-45582 tar backport uses openat2 via syscall().
# The pinned nanbield pseudo predates that interception and loses dirfd paths.
SRC_URI:append:class-native = " file://0001-ports-linux-pseudo_wrappers-Avoid-openat2-usage-via-s.patch"
