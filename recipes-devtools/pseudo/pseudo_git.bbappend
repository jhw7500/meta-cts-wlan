FILESEXTRAPATHS:prepend := "${THISDIR}/pseudo:"

# Ubuntu's CVE-2025-45582 tar backport uses openat2 via syscall().
# The pinned nanbield pseudo SRCREV ec6151a2b057109b3f798f151a36690af582e166
# predates that interception and loses dirfd paths. Drop this backport after
# the base recipe advances to upstream commit 472c8977 or later.
SRC_URI:append:class-native = " file://0001-ports-linux-pseudo_wrappers-Avoid-openat2-usage-via-s.patch"
