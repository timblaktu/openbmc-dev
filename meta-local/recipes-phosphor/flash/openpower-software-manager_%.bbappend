# Fix for installed-vs-shipped QA error
# The openpower-software-manager package installs files to both:
# - /usr/share/dbus-1/system.d/ (expected, already in FILES)
# - /usr/share/openpower-pnor-code-mgmt/ (additional location)
#
# This bbappend adds the additional location to FILES to prevent the QA error

FILES:${PN} += "${datadir}/openpower-pnor-code-mgmt/"