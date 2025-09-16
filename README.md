# OpenBMC Development Environment (Nix-based)

This repository provides a complete OpenBMC development environment using Nix flakes and FHS compatibility, avoiding the need for Ubuntu while maintaining full compatibility with OpenBMC's build system.

## System Requirements

- **RAM**: 16GB minimum, 32GB recommended for parallel builds
- **Disk**: 200GB+ free space (builds can consume 100GB+)
- **CPU**: 8+ cores recommended for reasonable build times
- **OS**: Any Linux with Nix support (NixOS, WSL2, etc.)

## Quick Start

### 1. Initialize the Environment

```bash
# Enter the Nix development shell
nix develop

# Initialize OpenBMC repositories and tools
init_openbmc

# Enter the FHS environment
openbmc-dev
```

### 2. Choose Target Platform

We'll use **romulus** (IBM POWER9) as the learning platform - it's the most stable with full CI support.

Other recommended platforms:
- `witherspoon` - IBM enterprise platform, well-documented
- `ast2600-evb` - ASPEED evaluation board for hardware-focused development
- `supermicro/x11spi` - Commercial server platform example

### 3. Build Your First Image

Inside the FHS environment (`openbmc-dev`):

```bash
# Navigate to OpenBMC directory
cd ~/openbmc-dev/openbmc

# Set up build for romulus platform
setup_openbmc romulus
# This creates a build/ directory and configures it

# Build the complete image (2-4 hours first time)
bitbake obmc-phosphor-image

# The image will be at:
# build/tmp/deploy/images/romulus/obmc-phosphor-image-romulus.static.mtd
```

### 4. Test with QEMU

```bash
# From within the FHS environment
cd ~/openbmc-dev/openbmc/build

# Copy the built image
cp tmp/deploy/images/romulus/obmc-phosphor-image-romulus.static.mtd ./

# Run QEMU (ports: SSH=2222, HTTPS=2443)
run_qemu obmc-phosphor-image-romulus.static.mtd

# In another terminal, access the BMC:
ssh root@127.0.0.1 -p 2222
# Password: 0penBmc (with a zero)

# Or access web interface:
# https://127.0.0.1:2443

# Exit QEMU: Ctrl+A, then X
```

### 5. Development Workflow

#### Modifying Existing Components

```bash
# Use devtool to modify a component (e.g., bmcweb)
devtool modify bmcweb

# Edit code in workspace/sources/bmcweb/
# Your changes here...

# Rebuild the component
devtool build bmcweb

# Deploy to running QEMU instance
devtool deploy-target bmcweb root@127.0.0.1:2222

# Test your changes
ssh root@127.0.0.1 -p 2222 'systemctl restart bmcweb'

# When satisfied, create patches
devtool finish bmcweb meta-phosphor
```

#### Building Individual Components

```bash
# Build specific recipes
bitbake phosphor-ipmi-host
bitbake bmcweb
bitbake entity-manager

# Clean and rebuild
bitbake -c clean bmcweb
bitbake bmcweb

# Force complete rebuild
bitbake -c cleansstate bmcweb
bitbake bmcweb
```

## Testing Framework

### Automated Testing with Robot Framework

```bash
# From outside FHS environment
cd ~/openbmc-dev

# Run basic connectivity tests
openbmc-test tests/ipmi/

# Or from within FHS environment
cd ~/openbmc-dev/openbmc-test-automation
robot -v OPENBMC_HOST:127.0.0.1:2222 \
      -v OPENBMC_USERNAME:root \
      -v OPENBMC_PASSWORD:0penBmc \
      tests/ipmi/
```

### Manual Testing Commands

SSH into the running BMC and explore:

```bash
# Check system state
obmcutil state

# View services
systemctl status phosphor-ipmi-host
systemctl status bmcweb

# Explore D-Bus
busctl tree xyz.openbmc_project.State.Host
busctl introspect xyz.openbmc_project.State.Host /xyz/openbmc_project/state/host0

# Monitor logs
journalctl -f -u bmcweb

# Check sensors
ipmitool sensor list
```

## Key Components

| Component | Description | Recipe Name |
|-----------|-------------|-------------|
| bmcweb | Web server & Redfish API | `bmcweb` |
| phosphor-ipmi-host | IPMI interface | `phosphor-ipmi-host` |
| entity-manager | Hardware inventory | `entity-manager` |
| phosphor-host-ipmid | IPMI daemon | `phosphor-host-ipmid` |
| phosphor-dbus-interfaces | D-Bus definitions | `phosphor-dbus-interfaces` |

## Project Structure

```
~/openbmc-dev/
├── openbmc/                        # Main OpenBMC repository
│   ├── build/                      # Build artifacts (created after setup)
│   │   ├── conf/local.conf        # Build configuration
│   │   ├── tmp/deploy/images/     # Built images
│   │   └── workspace/             # devtool workspace
│   ├── meta-*/                    # Yocto layers
│   └── setup                      # Environment setup script
├── openbmc-test-automation/        # Test suite
└── qemu-system-arm                 # Pre-built QEMU binary
```

## Common Tasks

### List Available Recipes
```bash
bitbake-layers show-recipes | grep phosphor
```

### Check Build Dependencies
```bash
bitbake -g obmc-phosphor-image
# Creates pn-buildlist and task-depends.dot
```

### Clean Build Artifacts
```bash
# Clean specific recipe
bitbake -c clean <recipe>

# Clean everything for a recipe
bitbake -c cleansstate <recipe>

# Nuclear option - clean everything
rm -rf tmp sstate-cache
```

### Speed Up Builds
```bash
# Edit build/conf/local.conf
BB_NUMBER_THREADS = "16"        # Parallel BitBake tasks
PARALLEL_MAKE = "-j 16"         # Parallel make jobs
```

## Environment Commands Reference

| Command | Description |
|---------|-------------|
| `init_openbmc` | Initialize repositories and download tools |
| `openbmc-dev` | Enter FHS development environment |
| `setup_openbmc <platform>` | Configure build for specific platform |
| `run_qemu <image> [machine]` | Start QEMU with built image |
| `bb` | Alias for bitbake |
| `devt` | Alias for devtool |
| `omc` | CD to OpenBMC directory |
| `openbmc-build` | Run BitBake from outside FHS |
| `openbmc-test` | Run Robot tests from outside FHS |

## Troubleshooting

### Build Failures
- Check logs: `build/tmp/log/cooker/<recipe>/`
- Verify disk space: `df -h` (need 100GB+ free)
- Clear state: `bitbake -c cleansstate <failing-recipe>`
- Continue on error: `bitbake -k obmc-phosphor-image`

### Common Build Issues
- **"bitbake: command not found"**: Ensure you've sourced the build environment with `source openbmc-env` before running bitbake
- **Build environment not set up**: The build scripts automatically handle this by sourcing openbmc-env

### QEMU Issues
- No output: Verify image path and machine type match
- Network issues: Check if ports 2222/2443 are in use
- Performance: Increase RAM with `-m 512` in run_qemu function

### Development Issues
- Changes not taking effect: Ensure you've run `devtool build` and `deploy-target`
- Can't modify recipe: Run `devtool reset <recipe>` first
- SDK issues: Source the environment before cross-compiling

## Next Steps

1. ✅ Build romulus image
2. ✅ Boot in QEMU and explore
3. ✅ Run test suite
4. 🔄 Modify a component (try bmcweb)
5. 📚 Learn D-Bus architecture
6. 🛠️ Create custom application
7. 🎯 Try hardware platform (ast2600-evb)

## Resources

- [OpenBMC Documentation](https://github.com/openbmc/docs)
- [Phosphor D-Bus Interfaces](https://github.com/openbmc/phosphor-dbus-interfaces)
- [Yocto Project Manual](https://docs.yoctoproject.org/)
- [OpenBMC Cheat Sheet](https://github.com/openbmc/docs/blob/master/cheatsheet.md)
- [Redfish API Specification](https://www.dmtf.org/standards/redfish)

## Architecture Overview

OpenBMC uses a service-oriented architecture:

```
┌─────────────────────────────────────────┐
│          Web Interface (Vue.js)          │
└─────────────┬───────────────────────────┘
              │ HTTPS/Redfish
┌─────────────▼───────────────────────────┐
│           bmcweb (Web Server)            │
└─────────────┬───────────────────────────┘
              │ D-Bus
┌─────────────▼───────────────────────────┐
│     Phosphor Services (D-Bus APIs)       │
├──────────────────────────────────────────┤
│ State │ Sensor │ Inventory │ Log │ etc. │
└─────────────┬───────────────────────────┘
              │
┌─────────────▼───────────────────────────┐
│       Hardware Abstraction Layer         │
│    (Entity Manager, Kernel Drivers)      │
└──────────────────────────────────────────┘
```

## License

This development environment setup is provided as-is for OpenBMC development.
OpenBMC itself is licensed under Apache 2.0.