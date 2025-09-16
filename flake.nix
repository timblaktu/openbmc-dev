{
  description = "OpenBMC Development Environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        
        # Python packages needed for OpenBMC
        pythonEnv = pkgs.python3.withPackages (ps: with ps; [
          pip
          pexpect
          gitpython
          jinja2
          subunit
          # Robot framework for testing
          robotframework
          robotframework-sshlibrary
          robotframework-requests
        ]);

        # Create FHS environment that mimics Ubuntu
        fhsEnv = pkgs.buildFHSEnv {
          name = "openbmc-dev";
          
          targetPkgs = pkgs: with pkgs; [
            # Core build tools
            gcc
            gnumake
            binutils
            file
            wget
            gawk
            diffstat
            bzip2
            cpio
            chrpath
            zstd
            lz4
            xz
            
            # Python and dependencies
            pythonEnv
            
            # Git and version control
            git
            git-lfs
            
            # Development tools
            glibc.dev
            glibc.static
            libgcc
            libxcrypt
            
            # Build dependencies
            pkg-config
            cmake
            meson
            ninja
            
            # Libraries
            openssl
            libusb1
            libftdi1
            dtc
            zlib
            SDL
            mesa
            
            # Networking tools
            iputils
            socat
            netcat
            
            # Terminal and debugging
            xterm
            gdb
            strace
            
            # QEMU for testing
            qemu
            
            # Additional utilities
            which
            hostname
            procps
            psmisc
            coreutils
            findutils
            gnugrep
            gnused
            gnutar
            patch
            patchelf
            rsync
            tree
            htop
            ncurses
            
            # Yocto/BitBake dependencies
            rpcsvc-proto
            libevent
            sqlite
            
            # For SDK
            bashInteractive
            
            # Additional tools
            curl
            jq
            tmux
          ];
          
          multiPkgs = pkgs: with pkgs; [
            # Libraries that might be needed in both architectures
            zlib
            ncurses
          ];
          
          runScript = "bash";
          
          profile = ''
            # Set up environment for OpenBMC development
            export LANG=C.UTF-8
            export LC_ALL=C.UTF-8
            
            # Python environment
            export PYTHONPATH="${pythonEnv}/${pythonEnv.sitePackages}:$PYTHONPATH"
            
            # Set up build environment variables
            export BB_ENV_PASSTHROUGH_ADDITIONS="MACHINE DISTRO TCMODE TCLIBC HTTP_PROXY http_proxy \
              HTTPS_PROXY https_proxy FTP_PROXY ftp_proxy ALL_PROXY all_proxy \
              NO_PROXY no_proxy SSH_AGENT_PID SSH_AUTH_SOCK BB_SRCREV_POLICY \
              SDKMACHINE BB_NUMBER_THREADS BB_NO_NETWORK PARALLEL_MAKE GIT_PROXY_COMMAND \
              SOCKS5_PASSWD SOCKS5_USER SCREENDIR STAMPS_DIR"
            
            # Increase file descriptor limits for BitBake
            ulimit -n 4096
            
            # Create directory structure if it doesn't exist
            if [ ! -d "$HOME/openbmc-dev" ]; then
              echo "Creating OpenBMC development directory structure..."
              mkdir -p "$HOME/openbmc-dev"
            fi
            
            # Set up convenience aliases
            alias bb='bitbake'
            alias devt='devtool'
            alias omc='cd $HOME/openbmc-dev/openbmc'
            
            # Function to set up OpenBMC environment for a specific platform
            setup_openbmc() {
              local platform="$1"
              if [ -z "$platform" ]; then
                echo "Usage: setup_openbmc <platform>"
                echo "Example platforms: romulus, witherspoon, ast2600-evb"
                return 1
              fi
              
              cd "$HOME/openbmc-dev/openbmc" || return 1
              
              case "$platform" in
                romulus)
                  TEMPLATECONF=meta-ibm/meta-romulus/conf/templates/default . openbmc-env
                  ;;
                witherspoon)
                  TEMPLATECONF=meta-ibm/meta-witherspoon/conf/templates/default . openbmc-env
                  ;;
                ast2600-evb)
                  TEMPLATECONF=meta-evb/meta-evb-aspeed/meta-evb-ast2600/conf/templates/default . openbmc-env
                  ;;
                *)
                  echo "Unknown platform: $platform"
                  echo "Setting up with TEMPLATECONF=$platform"
                  TEMPLATECONF="$platform" . openbmc-env
                  ;;
              esac
            }
            
            # Function to run QEMU with proper settings
            run_qemu() {
              local image="$1"
              local machine="''${2:-romulus-bmc}"
              
              if [ ! -f "$image" ]; then
                echo "Error: Image file not found: $image"
                return 1
              fi
              
              echo "Starting QEMU for $machine with image: $image"
              echo "SSH will be available on port 2222"
              echo "HTTPS will be available on port 2443"
              echo "Press Ctrl+A, then X to exit QEMU"
              
              qemu-system-arm -m 256 -M "$machine" -nographic \
                -drive file="$image",format=raw,if=mtd \
                -net nic -net user,hostfwd=:127.0.0.1:2222-:22,hostfwd=:127.0.0.1:2443-:443,hostname=qemu
            }
            
            # Print welcome message
            echo "╔══════════════════════════════════════════════════════════════╗"
            echo "║            OpenBMC Development Environment (Nix)              ║"
            echo "╚══════════════════════════════════════════════════════════════╝"
            echo ""
            echo "Quick Start:"
            echo "  1. Clone OpenBMC:     init_openbmc"
            echo "  2. Set up platform:   setup_openbmc romulus"
            echo "  3. Build image:       bitbake obmc-phosphor-image"
            echo "  4. Run in QEMU:       run_qemu <path-to-image.mtd>"
            echo ""
            echo "Available commands:"
            echo "  - setup_openbmc <platform>  : Configure build for platform"
            echo "  - run_qemu <image> [machine]: Start QEMU with built image"
            echo "  - bb (alias for bitbake)    : Run BitBake commands"
            echo "  - devt (alias for devtool)  : Development tool"
            echo "  - omc                       : CD to OpenBMC directory"
            echo ""
            echo "Environment: FHS compatibility layer active"
            echo "Python:      ${pythonEnv.interpreter}"
            echo "Working dir: $HOME/openbmc-dev"
            echo ""
          '';
        };

        # Helper scripts for common tasks
        initScript = pkgs.writeShellScriptBin "init_openbmc" ''
          #!/usr/bin/env bash
          set -euo pipefail
          
          echo "Initializing OpenBMC development environment..."
          
          # Create directory structure
          mkdir -p "$HOME/openbmc-dev"
          cd "$HOME/openbmc-dev"
          
          # Clone OpenBMC if not already present
          if [ ! -d "openbmc" ]; then
            echo "Cloning OpenBMC repository..."
            git clone https://github.com/openbmc/openbmc.git
            echo "✓ OpenBMC cloned successfully"
          else
            echo "✓ OpenBMC repository already exists"
          fi
          
          # Clone test automation if not present
          if [ ! -d "openbmc-test-automation" ]; then
            echo "Cloning OpenBMC test automation..."
            git clone https://github.com/openbmc/openbmc-test-automation.git
            echo "✓ Test automation cloned successfully"
          else
            echo "✓ Test automation already exists"
          fi
          
          # Download pre-built QEMU if not present
          if [ ! -f "qemu-system-arm" ]; then
            echo "Downloading pre-built OpenBMC QEMU..."
            wget -q https://jenkins.openbmc.org/job/latest-qemu-x86/lastSuccessfulBuild/artifact/qemu/build/qemu-system-arm
            chmod +x qemu-system-arm
            echo "✓ QEMU downloaded successfully"
          else
            echo "✓ QEMU already downloaded"
          fi
          
          echo ""
          echo "═══════════════════════════════════════════════════════════════"
          echo "OpenBMC development environment initialized!"
          echo ""
          echo "Next steps:"
          echo "  1. Enter FHS environment: openbmc-dev"
          echo "  2. Set up build:          setup_openbmc romulus"
          echo "  3. Build image:           bitbake obmc-phosphor-image"
          echo "═══════════════════════════════════════════════════════════════"
        '';

        # Build helper script
        buildHelper = pkgs.writeShellScriptBin "openbmc-build" ''
          #!/usr/bin/env bash
          ${fhsEnv}/bin/openbmc-dev -c "
            cd \$HOME/openbmc-dev/openbmc/build
            bitbake \$@
          "
        '';

        # Test runner script
        testRunner = pkgs.writeShellScriptBin "openbmc-test" ''
          #!/usr/bin/env bash
          ${fhsEnv}/bin/openbmc-dev -c "
            cd \$HOME/openbmc-dev/openbmc-test-automation
            robot -v OPENBMC_HOST:127.0.0.1:2222 -v OPENBMC_USERNAME:root -v OPENBMC_PASSWORD:0penBmc \$@
          "
        '';

      in
      {
        packages = {
          default = fhsEnv;
          inherit fhsEnv;
        };
        
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            fhsEnv
            initScript
            buildHelper
            testRunner
          ];
          
          shellHook = ''
            echo "╔══════════════════════════════════════════════════════════════╗"
            echo "║     OpenBMC Development Environment - Nix Shell Ready         ║"
            echo "╚══════════════════════════════════════════════════════════════╝"
            echo ""
            echo "Available commands:"
            echo "  init_openbmc    - Initialize OpenBMC repositories and tools"
            echo "  openbmc-dev     - Enter FHS development environment"
            echo "  openbmc-build   - Run BitBake builds from outside FHS"
            echo "  openbmc-test    - Run Robot Framework tests"
            echo ""
            echo "Quick start:"
            echo "  1. Run: init_openbmc"
            echo "  2. Run: openbmc-dev"
            echo "  3. Inside FHS: setup_openbmc romulus"
            echo "  4. Inside FHS: bitbake obmc-phosphor-image"
            echo ""
          '';
        };
        
        apps.default = {
          type = "app";
          program = "${fhsEnv}/bin/openbmc-dev";
        };
      });
}