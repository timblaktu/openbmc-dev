#!/usr/bin/env bash
# OpenBMC QEMU Testing Script
# This script helps you test your built OpenBMC image in QEMU

set -e

echo "╔══════════════════════════════════════════════════════════════╗"
echo "║             OpenBMC QEMU Testing Environment                  ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo ""

# Run in FHS environment
nix develop --command openbmc-dev -c bash << 'EOF'
cd ~/openbmc-dev/openbmc/build

# Find the latest built image
IMAGE_PATH=$(find tmp/deploy/images/romulus -name "obmc-phosphor-image-romulus*.static.mtd" -type f 2>/dev/null | head -1)

if [ -z "$IMAGE_PATH" ]; then
    echo "❌ No built image found!"
    echo ""
    echo "Please build the image first with: ./start-build.sh"
    echo ""
    exit 1
fi

echo "Found image: $IMAGE_PATH"
echo ""
echo "QEMU Configuration:"
echo "  - Machine: romulus-bmc (IBM POWER9)"
echo "  - RAM: 256MB"
echo "  - Network: User mode with port forwarding"
echo ""
echo "Access methods:"
echo "  - SSH: ssh root@127.0.0.1 -p 2222"
echo "  - Web UI: https://127.0.0.1:2443"
echo "  - Default password: 0penBmc (with zero, not O)"
echo ""
echo "Controls:"
echo "  - Exit QEMU: Ctrl+A, then X"
echo "  - QEMU Monitor: Ctrl+A, then C"
echo ""
echo "Starting QEMU..."
echo "════════════════════════════════════════════════════════════════"
echo ""

# Copy image to a convenient location
cp "$IMAGE_PATH" ./test-image.mtd

# Start QEMU
qemu-system-arm -m 256 -M romulus-bmc -nographic \
    -drive file=./test-image.mtd,format=raw,if=mtd \
    -net nic -net user,hostfwd=:127.0.0.1:2222-:22,hostfwd=:127.0.0.1:2443-:443,hostname=qemu
EOF