#!/usr/bin/env bash
# Build OpenBMC image for romulus platform

set -e

echo "Building OpenBMC for romulus (IBM POWER9) platform..."
echo "First build: 2-4 hours | Incremental: 30-60 minutes | Space needed: ~100GB"
echo ""

# Run build in FHS environment
nix develop --command openbmc-dev -c bash << 'EOF'
cd ~/openbmc-dev/openbmc
TEMPLATECONF=meta-ibm/meta-romulus/conf/templates/default source openbmc-env
cd build

# Configure parallel build
CORES=$(nproc)
if ! grep -q "^BB_NUMBER_THREADS" conf/local.conf; then
    echo "BB_NUMBER_THREADS = \"$CORES\"" >> conf/local.conf
    echo "PARALLEL_MAKE = \"-j $CORES\"" >> conf/local.conf
fi

# Build the image
bitbake obmc-phosphor-image

if [ $? -eq 0 ]; then
    echo "Build complete! Image at: tmp/deploy/images/romulus/obmc-phosphor-image-romulus.static.mtd"
else
    echo "Build failed. Check logs in: ~/openbmc-dev/openbmc/build/tmp/log/"
fi
EOF