# Remove -dev package conflict with bind-dev to allow SDK generation
# when both dhcp-relay and bind are in the image
RCONFLICTS:${PN}-dev = ""
