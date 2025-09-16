#!/usr/bin/env bash
# Setup script to add meta-local layer to the build configuration

set -e

echo "Setting up meta-local layer for OpenBMC build fixes..."

# Create the layer conf if it doesn't exist
if [ ! -f /home/tim/src/bmc/meta-local/conf/layer.conf ]; then
    echo "Creating meta-local layer configuration..."
    mkdir -p /home/tim/src/bmc/meta-local/conf
    cat > /home/tim/src/bmc/meta-local/conf/layer.conf << 'EOF'
# Meta-local layer configuration
BBPATH .= ":${LAYERDIR}"

# Add recipes-* and images directories to BBFILES
BBFILES += "${LAYERDIR}/recipes-*/*/*.bb \
            ${LAYERDIR}/recipes-*/*/*.bbappend \
            ${LAYERDIR}/images/*.bb"

BBFILE_COLLECTIONS += "meta-local"
BBFILE_PATTERN_meta-local = "^${LAYERDIR}/"
BBFILE_PRIORITY_meta-local = "99"

LAYERVERSION_meta-local = "1"
LAYERDEPENDS_meta-local = "core phosphor openpower"
LAYERSERIES_COMPAT_meta-local = "styhead scarthgap"
EOF
fi

# Check if the layer is already added to bblayers.conf
if grep -q "meta-local" /home/tim/openbmc-dev/openbmc/build/conf/bblayers.conf 2>/dev/null; then
    echo "meta-local layer is already configured in bblayers.conf"
else
    echo "Adding meta-local layer to bblayers.conf..."
    # Create a symlink in the openbmc directory for easier access
    if [ ! -e /home/tim/openbmc-dev/openbmc/meta-local ]; then
        ln -s /home/tim/src/bmc/meta-local /home/tim/openbmc-dev/openbmc/meta-local
    fi
    
    # Add the layer to bblayers.conf
    sed -i '/meta-ibm\/meta-romulus/a\  /home/tim/openbmc-dev/openbmc/meta-local \\' \
        /home/tim/openbmc-dev/openbmc/build/conf/bblayers.conf
    
    echo "meta-local layer added to bblayers.conf"
fi

echo "Setup complete! The meta-local layer is ready."
echo ""
echo "The following fix has been applied:"
echo "- openpower-software-manager: Added missing FILES entries for installed files"
echo ""
echo "You can now run ./start-build.sh to rebuild with the fix applied."