# OpenBMC Build Fix Log

## Issue: openpower-software-manager QA Error (2024-09-16)

### Problem
The build was failing with the following error:
```
ERROR: openpower-software-manager-1.0+git-r1 do_package: QA Issue: openpower-software-manager: Files/directories were installed but not shipped in any package:
  /usr/share/openpower-pnor-code-mgmt
  /usr/share/openpower-pnor-code-mgmt/org.open_power.Software.Host.Updater.conf
```

### Root Cause
The openpower-software-manager package installs the configuration file to TWO locations:
1. `/usr/share/dbus-1/system.d/org.open_power.Software.Host.Updater.conf` (expected, already in FILES)
2. `/usr/share/openpower-pnor-code-mgmt/org.open_power.Software.Host.Updater.conf` (additional, not in FILES)

The recipe's FILES directive only accounted for the first location, causing the QA check to fail.

### Solution
Created a local bbappend file to add the missing directory to the FILES directive:
- Created `meta-local` layer in `/home/tim/src/bmc/meta-local/`
- Added bbappend: `meta-local/recipes-phosphor/flash/openpower-software-manager_%.bbappend`
- Content: `FILES:${PN} += "${datadir}/openpower-pnor-code-mgmt/"`
- Added meta-local layer to `bblayers.conf`

### Files Created/Modified
1. `/home/tim/src/bmc/meta-local/recipes-phosphor/flash/openpower-software-manager_%.bbappend` - The fix
2. `/home/tim/src/bmc/meta-local/conf/layer.conf` - Layer configuration
3. `/home/tim/src/bmc/setup-local-layer.sh` - Script to setup the layer
4. `/home/tim/src/bmc/test-fix.sh` - Script to test the fix
5. `/home/tim/openbmc-dev/openbmc/build/conf/bblayers.conf` - Added meta-local layer

### Testing
Run `./test-fix-direct.sh` to verify the fix works for just the openpower-software-manager package.
Once verified, run `./start-build.sh` to build the complete image.

### Fix Status: ✅ SUCCESSFUL
The openpower-software-manager package now builds successfully. The issue was resolved by:
1. Adding missing FILES directive for `/usr/share/openpower-pnor-code-mgmt/`
2. Fixing layer compatibility (LAYERSERIES_COMPAT set to "walnascar")
3. Correcting layer dependencies (using actual layer names: phosphor-layer, openpower-layer)

### Note on Persistence
This fix uses a local overlay layer that persists between builds. The meta-local layer can be used for additional fixes or customizations as needed.