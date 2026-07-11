#!/bin/bash
# run-local.sh - Run the Linux Development Environment Setup playbook locally
#
# Usage:
#   ./scripts/run-local.sh                # Full installation
#   ./scripts/run-local.sh --minimal      # Dev tools only (no GPU)
#   ./scripts/run-local.sh --no-cuda      # Skip CUDA
#   ./scripts/run-local.sh --no-driver    # Skip NVIDIA driver
#   ./scripts/run-local.sh --help         # Show help

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Log file
LOG_FILE="${LOG_FILE:-/tmp/linux-dev-setup-$(date +%Y%m%d-%H%M%S).log}"
CONTROLLER_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/ansible-new-linux-setup"
CONTROLLER_VENV="$CONTROLLER_HOME/controller-venv"
COLLECTIONS_PATH="$CONTROLLER_HOME/collections"

# Cleanup function for trap
cleanup() {
    local exit_code=$?
    if [ $exit_code -ne 0 ]; then
        echo -e "\n${RED}=========================================${NC}"
        echo -e "${RED}Setup failed with exit code: $exit_code${NC}"
        echo -e "${RED}=========================================${NC}"
        echo -e "${YELLOW}Log file saved at: ${LOG_FILE}${NC}"
        echo -e "${YELLOW}Review the log for details about the failure${NC}"
        echo ""
        echo -e "Common issues and solutions:"
        echo -e "  1. Network connectivity - Check internet connection"
        echo -e "  2. Insufficient permissions - Ensure sudo access"
        echo -e "  3. Missing dependencies - Run: sudo apt update (or dnf update)"
        echo -e "  4. Disk space - Check: df -h"
        echo ""
        echo -e "For support, check README.md or share the log file"
    fi
}

# Set trap for cleanup
trap cleanup EXIT

# Logging function
log() {
    echo -e "$@" | tee -a "$LOG_FILE"
}

# Error handler
error_exit() {
    log "${RED}ERROR: $1${NC}"
    exit 1
}

# Help function
show_help() {
    cat << EOF
Linux Development Environment Setup - Local Runner

Usage: $0 [OPTIONS]

Options:
  (none)          Full installation with all components
  --minimal       Minimal installation (dev tools only, no GPU)
  --no-cuda       Skip CUDA toolkit installation
  --no-driver     Skip NVIDIA driver installation
  --no-docker     Skip Docker installation
  --no-ollama     Skip Ollama + Open WebUI installation
  --help, -h      Show this help message

Installation Profiles:
  Full (default):
    - Zsh + Oh My Zsh + Powerlevel10k
    - pyenv, nvm, Homebrew
    - AI coding tools (Cursor, Claude Code, Gemini, Codex)
    - NVIDIA driver (if GPU present, skipped on WSL2/Raspbian)
    - Docker + NVIDIA Container Toolkit
    - CUDA toolkit
    - Ollama + Open WebUI

  Minimal (--minimal):
    - Zsh + Oh My Zsh + Powerlevel10k
    - pyenv, nvm, Homebrew
    - AI coding tools
    (No GPU/Docker components)

Examples:
  $0                          # Full installation
  $0 --minimal                # Dev tools only
  $0 --no-cuda                # Everything except CUDA
  $0 --no-driver              # Skip driver (useful for WSL2)
  $0 --minimal --with-docker  # Minimal + Docker

Advanced (ansible-playbook direct):
  ansible-playbook main.yml -i "localhost," -c local \\
    -e "with_cuda=false" -K

Environment Variables:
  LOG_FILE    Override log file location

For more information, see README.md
EOF
    exit 0
}

# Default options
EXTRA_VARS=""

log "${BLUE}=========================================${NC}"
log "${BLUE}Linux Dev Setup - Validation${NC}"
log "${BLUE}=========================================${NC}"
log "Log file: ${LOG_FILE}"
log ""

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --minimal)
            log "${YELLOW}Mode: Minimal installation (dev tools only)${NC}"
            EXTRA_VARS="${EXTRA_VARS} with_driver=false with_docker=false with_cuda=false with_ollama=false"
            shift
            ;;
        --no-cuda)
            log "${YELLOW}Skipping CUDA toolkit installation${NC}"
            EXTRA_VARS="${EXTRA_VARS} with_cuda=false"
            shift
            ;;
        --no-driver)
            log "${YELLOW}Skipping NVIDIA driver installation${NC}"
            EXTRA_VARS="${EXTRA_VARS} with_driver=false"
            shift
            ;;
        --no-docker)
            log "${YELLOW}Skipping Docker installation${NC}"
            EXTRA_VARS="${EXTRA_VARS} with_docker=false with_ollama=false"
            shift
            ;;
        --no-ollama)
            log "${YELLOW}Skipping Ollama installation${NC}"
            EXTRA_VARS="${EXTRA_VARS} with_ollama=false"
            shift
            ;;
        --with-docker)
            # Allow adding docker to minimal mode
            EXTRA_VARS="${EXTRA_VARS} with_docker=true"
            shift
            ;;
        --help|-h)
            show_help
            ;;
        *)
            error_exit "Unknown option: $1\nRun '$0 --help' for usage information"
            ;;
    esac
done

# If no mode specified, default to full
if [ -z "$EXTRA_VARS" ]; then
    log "${GREEN}Mode: Full installation${NC}"
fi

log ""

# Validate environment
log "${BLUE}Validating environment...${NC}"

if [[ $EUID -eq 0 ]]; then
    error_exit "Run this script as a regular user; it requests sudo only for privileged tasks."
fi

# Check sudo access
if ! sudo -n true 2>/dev/null; then
    log "${YELLOW}⚠${NC}  Sudo access requires password (will prompt later)"
else
    log "${GREEN}✓${NC} Sudo access available"
fi

# Check HTTPS connectivity. ICMP is commonly blocked on otherwise healthy networks.
if ! curl -fsSIL --max-time 10 https://github.com/ &> /dev/null; then
    error_exit "No internet connectivity detected. Please check your network connection."
fi
log "${GREEN}✓${NC} Internet connectivity verified"

# Check if we're in the right directory
if [ ! -f "main.yml" ]; then
    # Try to find main.yml in parent directory
    if [ -f "../main.yml" ]; then
        cd ..
        log "${YELLOW}⚠${NC}  Changed directory to $(pwd)"
    else
        error_exit "main.yml not found!\nPlease run this script from the ansible-new-linux-setup directory or its scripts/ subdirectory\nCurrent directory: $(pwd)"
    fi
fi
log "${GREEN}✓${NC} Found main.yml in current directory"

# Check for required files
if [ ! -f "ansible.cfg" ]; then
    log "${YELLOW}⚠${NC}  ansible.cfg not found (optional)"
fi

# Check available disk space (need at least 10GB)
AVAILABLE_SPACE=$(df -BG . | awk 'NR==2 {print $4}' | sed 's/G//')
if [ "$AVAILABLE_SPACE" -lt 10 ]; then
    error_exit "Insufficient disk space. Available: ${AVAILABLE_SPACE}GB, Required: 10GB minimum"
fi
log "${GREEN}✓${NC} Sufficient disk space: ${AVAILABLE_SPACE}GB available"

# Detect OS
if [ -f /etc/os-release ]; then
    # This file exists on supported Linux targets.
    # shellcheck disable=SC1091
    source /etc/os-release
    log "${GREEN}✓${NC} OS detected: $ID $VERSION_ID"

    # Check if supported
    case "$ID" in
        ubuntu|debian|fedora|raspbian)
            log "${GREEN}✓${NC} Supported distribution: $ID"
            ;;
        *)
            log "${YELLOW}⚠${NC}  Warning: Untested distribution: $ID"
            log "${YELLOW}⚠${NC}  Playbook is designed for Ubuntu, Debian, Fedora, or Raspbian"
            log "${YELLOW}⚠${NC}  Proceeding anyway, but some features may not work"
            ;;
    esac
else
    log "${YELLOW}⚠${NC}  Could not detect OS version"
fi

# Check for WSL2
if grep -qi microsoft /proc/version 2>/dev/null || grep -q WSL /proc/version 2>/dev/null; then
    log "${YELLOW}⚠${NC}  WSL2 detected"
    log "${YELLOW}ℹ${NC}   NVIDIA driver installation will be skipped (use Windows host driver)"
    log "${YELLOW}ℹ${NC}   You can still install CUDA toolkit: --no-driver"
fi

log ""

# Bootstrap a private, hash-locked Ansible controller instead of modifying the
# distribution Python installation.
log "${BLUE}Preparing pinned Ansible controller...${NC}"
PYTHON_MINOR=$(python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')
case "$PYTHON_MINOR" in
    3.11) CONTROLLER_LOCK="requirements-controller-py311.lock" ;;
    3.12|3.13|3.14) CONTROLLER_LOCK="requirements-controller-py312.lock" ;;
    *) error_exit "Python 3.11-3.14 is required; found Python $PYTHON_MINOR" ;;
esac

if ! python3 -m venv --help &> /dev/null; then
    if command -v apt &> /dev/null; then
        {
            sudo apt update
            sudo apt install -y python3-venv
        } >> "$LOG_FILE" 2>&1
    elif command -v dnf &> /dev/null; then
        { sudo dnf install -y python3-libs; } >> "$LOG_FILE" 2>&1
    else
        error_exit "Python venv support is missing and no supported package manager was found."
    fi
fi

mkdir -p "$CONTROLLER_HOME" "$COLLECTIONS_PATH"
if [[ ! -x "$CONTROLLER_VENV/bin/python" ]]; then
    python3 -m venv "$CONTROLLER_VENV"
fi
if ! "$CONTROLLER_VENV/bin/python" -m pip install --require-hashes -r "$CONTROLLER_LOCK" >> "$LOG_FILE" 2>&1; then
    error_exit "Failed to install the hash-locked Ansible controller."
fi
ANSIBLE_PLAYBOOK="$CONTROLLER_VENV/bin/ansible-playbook"
ANSIBLE_GALAXY="$CONTROLLER_VENV/bin/ansible-galaxy"
export ANSIBLE_COLLECTIONS_PATH="$COLLECTIONS_PATH"
ANSIBLE_VERSION=$($ANSIBLE_PLAYBOOK --version | head -n1)
log "${GREEN}✓${NC} Pinned controller ready: $ANSIBLE_VERSION"

# Install dependencies if requirements.yml exists
if [ -f "requirements.yml" ]; then
    log "${BLUE}Installing Ansible dependencies...${NC}"
    if ! "$ANSIBLE_GALAXY" collection install -p "$COLLECTIONS_PATH" -r requirements.yml >> "$LOG_FILE" 2>&1; then
        error_exit "Failed to install Ansible dependencies. Check the log file for details."
    fi
    log "${GREEN}✓${NC} Ansible dependencies installed"
fi

log ""
log "${BLUE}=========================================${NC}"
log "${BLUE}Starting Ansible Playbook Execution${NC}"
log "${BLUE}=========================================${NC}"
log "Target user: $USER"
log "Configuration: ${EXTRA_VARS:-default (full installation)}"
log ""
log "${YELLOW}This may take 15-30 minutes depending on your system...${NC}"
log ""

# Run the playbook with error handling
if ! "$ANSIBLE_PLAYBOOK" main.yml \
    -i "localhost," \
    -c local \
    ${EXTRA_VARS:+-e "$EXTRA_VARS"} \
    -K 2>&1 | tee -a "$LOG_FILE"; then
    error_exit "Ansible playbook execution failed. Review the log at: ${LOG_FILE}"
fi

log ""
log "${GREEN}=========================================${NC}"
log "${GREEN}✓ Setup Completed Successfully!${NC}"
log "${GREEN}=========================================${NC}"
log ""
log "${BLUE}Next Steps:${NC}"
log ""

# Provide context-specific next steps
if [[ "$EXTRA_VARS" =~ "with_docker=false" ]]; then
    : # Docker not installed, skip docker instructions
else
    log "${YELLOW}Docker Group Activation:${NC}"
    log "  To use Docker without sudo, activate the docker group:"
    log "    Option 1: Log out and log back in (recommended)"
    log "    Option 2: Run 'newgrp docker' in this terminal"
    log "    Option 3: Open a new terminal session"
    log "  Test with: docker ps"
    log ""
fi

log "${YELLOW}Shell Configuration:${NC}"
log "  1. Reload shell: exec zsh"
log "  2. Configure Powerlevel10k: p10k configure"
log ""

log "${YELLOW}Python Development:${NC}"
log "  Install Python versions: pyenv install 3.12.0"
log "  Set global version: pyenv global 3.12.0"
log ""

log "${YELLOW}Node.js Development:${NC}"
log "  Install LTS: nvm install --lts"
log "  Set default: nvm alias default lts/*"
log ""

if [[ ! "$EXTRA_VARS" =~ "with_driver=false" ]]; then
    log "${YELLOW}GPU Testing (if driver installed):${NC}"
    log "  Test driver: nvidia-smi"
    if [[ ! "$EXTRA_VARS" =~ "with_cuda=false" ]]; then
        log "  Test CUDA: nvcc --version"
    fi
    log ""
fi

log "Documentation:"
log "  - Full guide: README.md"
log "  - Architecture: ARCHITECTURE.md"
log ""
log "Log file saved at: ${LOG_FILE}"
log "${GREEN}Setup complete for user: $USER${NC}"
log ""
