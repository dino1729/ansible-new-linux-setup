#!/bin/bash
# minimal-install.sh
# Lightweight installation script for Raspberry Pi and memory-constrained systems
# Installs: Zsh + Oh My Zsh, pyenv, Homebrew (Linux), nvm
# Equivalent to: ansible-playbook main.yml -e "with_coding_tools=false with_driver=false with_docker=false with_cuda=false with_ollama=false"

set -euo pipefail

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Reproducible upstream revisions.
OH_MY_ZSH_VERSION="677a4592b18c08ddea737f8aca70bac0e9fc9313"
ZSH_AUTOSUGGESTIONS_VERSION="85919cd1ffa7d2d5412f6d3fe437ebdbeeec4fc5"
ZSH_SYNTAX_HIGHLIGHTING_VERSION="1d85c692615a25fe2293bdd44b34c217d5d2bf04"
POWERLEVEL10K_VERSION="9253fb1c5034410c43a0c681ff8294181c54016c"
PYENV_VERSION="v2.6.27"
HOMEBREW_VERSION="bc79adb5a1b159934333c32c9cd02dec02c85fb2"
NVM_VERSION="v0.40.4"
NVM_INSTALL_SHA256="4b7412c49960c7d31e8df72da90c1fb5b8cccb419ac99537b737028d497aba4f"
NODE_VERSION="24.18.0"

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if running as root
if [[ $EUID -eq 0 ]]; then
   log_error "This script should not be run as root. Run as regular user with sudo privileges."
   exit 1
fi

# Get the actual user (in case sudo was used)
INSTALL_USER="${SUDO_USER:-$USER}"
USER_HOME=$(getent passwd "$INSTALL_USER" | cut -d: -f6)
if [[ -z "$USER_HOME" ]]; then
    log_error "Unable to resolve home directory for $INSTALL_USER"
    exit 1
fi

verify_sha256() {
    local file=$1
    local expected=$2
    local actual
    if command -v sha256sum >/dev/null 2>&1; then
        actual=$(sha256sum "$file" | awk '{print $1}')
    else
        actual=$(shasum -a 256 "$file" | awk '{print $1}')
    fi
    [[ "$actual" == "$expected" ]] || {
        log_error "Checksum verification failed for $file"
        return 1
    }
}

log_info "========================================="
log_info "Minimal Linux Development Setup"
log_info "========================================="
log_info "Installing for user: $INSTALL_USER"
log_info "Home directory: $USER_HOME"
log_info ""
log_info "Components to install:"
log_info "  1. Zsh with Oh My Zsh + Powerlevel10k"
log_info "  2. pyenv (Python version manager)"
log_info "  3. Homebrew (Linux package manager)"
log_info "  4. nvm (Node.js version manager)"
log_info "========================================="
echo ""

# Check disk space (minimum 5GB for minimal install)
log_info "Checking disk space..."
AVAILABLE_SPACE=$(df / | awk 'NR==2 {print $4}')
REQUIRED_SPACE=5242880  # 5GB in KB
if [[ $AVAILABLE_SPACE -lt $REQUIRED_SPACE ]]; then
    log_warning "Low disk space detected: $((AVAILABLE_SPACE / 1024 / 1024))GB available"
    log_warning "At least 5GB recommended, but continuing anyway..."
else
    log_success "Disk space check passed: $((AVAILABLE_SPACE / 1024 / 1024))GB available"
fi
echo ""

# Detect OS
if [[ -f /etc/os-release ]]; then
    # This file exists on supported Linux targets.
    # shellcheck disable=SC1091
    . /etc/os-release
    OS_FAMILY="$ID"
    log_info "Detected OS: $PRETTY_NAME"
else
    log_error "Cannot detect OS. /etc/os-release not found."
    exit 1
fi

# Function to install packages based on OS
install_packages() {
    local packages=("$@")
    log_info "Installing system packages: ${packages[*]}"
    
    if [[ "$OS_FAMILY" == "ubuntu" ]] || [[ "$OS_FAMILY" == "debian" ]] || [[ "$OS_FAMILY" == "raspbian" ]]; then
        sudo apt-get update -qq
        sudo apt-get install -y "${packages[@]}"
    elif [[ "$OS_FAMILY" == "fedora" ]]; then
        sudo dnf install -y "${packages[@]}"
    else
        log_error "Unsupported OS family: $OS_FAMILY"
        exit 1
    fi
}

#############################################
# 1. ZSH SETUP
#############################################
log_info "========================================="
log_info "Step 1/4: Installing Zsh with Oh My Zsh"
log_info "========================================="

# Install Zsh and prerequisites
if [[ "$OS_FAMILY" == "ubuntu" ]] || [[ "$OS_FAMILY" == "debian" ]] || [[ "$OS_FAMILY" == "raspbian" ]]; then
    install_packages zsh git fonts-font-awesome
elif [[ "$OS_FAMILY" == "fedora" ]]; then
    install_packages zsh git fontawesome-fonts
fi

# Backup existing .zshrc
if [[ -f "$USER_HOME/.zshrc" ]] && [[ ! -d "$USER_HOME/.oh-my-zsh" ]]; then
    BACKUP_FILE="$USER_HOME/.zshrc.backup.$(date +%Y%m%d_%H%M%S)"
    log_info "Backing up existing .zshrc to $BACKUP_FILE"
    cp "$USER_HOME/.zshrc" "$BACKUP_FILE"
fi

# Install Oh My Zsh
if [[ ! -d "$USER_HOME/.oh-my-zsh" ]]; then
    log_info "Installing Oh My Zsh..."
    su - "$INSTALL_USER" -c "git clone https://github.com/ohmyzsh/ohmyzsh.git '$USER_HOME/.oh-my-zsh'"
    log_success "Oh My Zsh installed"
fi
su - "$INSTALL_USER" -c "git -C '$USER_HOME/.oh-my-zsh' fetch --depth=1 origin '$OH_MY_ZSH_VERSION' && git -C '$USER_HOME/.oh-my-zsh' checkout --detach '$OH_MY_ZSH_VERSION'"

# Install Zsh plugins
log_info "Installing Zsh plugins..."
ZSH_CUSTOM="$USER_HOME/.oh-my-zsh/custom"

# zsh-autosuggestions
if [[ ! -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ]]; then
    su - "$INSTALL_USER" -c "git clone https://github.com/zsh-users/zsh-autosuggestions $ZSH_CUSTOM/plugins/zsh-autosuggestions"
fi
su - "$INSTALL_USER" -c "git -C '$ZSH_CUSTOM/plugins/zsh-autosuggestions' fetch --depth=1 origin '$ZSH_AUTOSUGGESTIONS_VERSION' && git -C '$ZSH_CUSTOM/plugins/zsh-autosuggestions' checkout --detach '$ZSH_AUTOSUGGESTIONS_VERSION'"

# zsh-syntax-highlighting
if [[ ! -d "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" ]]; then
    su - "$INSTALL_USER" -c "git clone https://github.com/zsh-users/zsh-syntax-highlighting.git $ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
fi
su - "$INSTALL_USER" -c "git -C '$ZSH_CUSTOM/plugins/zsh-syntax-highlighting' fetch --depth=1 origin '$ZSH_SYNTAX_HIGHLIGHTING_VERSION' && git -C '$ZSH_CUSTOM/plugins/zsh-syntax-highlighting' checkout --detach '$ZSH_SYNTAX_HIGHLIGHTING_VERSION'"

# Powerlevel10k theme
if [[ ! -d "$ZSH_CUSTOM/themes/powerlevel10k" ]]; then
    log_info "Installing Powerlevel10k theme..."
    su - "$INSTALL_USER" -c "git clone --depth=1 https://github.com/romkatv/powerlevel10k.git $ZSH_CUSTOM/themes/powerlevel10k"
fi
su - "$INSTALL_USER" -c "git -C '$ZSH_CUSTOM/themes/powerlevel10k' fetch --depth=1 origin '$POWERLEVEL10K_VERSION' && git -C '$ZSH_CUSTOM/themes/powerlevel10k' checkout --detach '$POWERLEVEL10K_VERSION'"

# Configure .zshrc without replacing user-owned content.
log_info "Configuring .zshrc..."
touch "$USER_HOME/.zshrc"
if ! grep -q '^# BEGIN ANSIBLE MANAGED BLOCK - Oh My Zsh Configuration$' "$USER_HOME/.zshrc"; then
cat >> "$USER_HOME/.zshrc" <<'ZSHRC_EOF'
# BEGIN ANSIBLE MANAGED BLOCK - Oh My Zsh Configuration
# Add local bin to PATH
export PATH="$HOME/.local/bin:$PATH"

# Path to your oh-my-zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load
ZSH_THEME="powerlevel10k/powerlevel10k"

# Which plugins would you like to load?
plugins=(
    git
    zsh-autosuggestions
    zsh-syntax-highlighting
)

source $ZSH/oh-my-zsh.sh

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# Custom aliases
alias lt='ls -ltrh'
# END ANSIBLE MANAGED BLOCK - Oh My Zsh Configuration

ZSHRC_EOF
fi

chown "$INSTALL_USER:$INSTALL_USER" "$USER_HOME/.zshrc"
chmod 644 "$USER_HOME/.zshrc"

# Change default shell to Zsh
if [[ "$SHELL" != *"zsh"* ]]; then
    log_info "Changing default shell to Zsh..."
    sudo chsh -s /bin/zsh "$INSTALL_USER"
    log_success "Default shell changed to Zsh"
fi

log_success "Zsh setup complete!"
echo ""

#############################################
# 2. PYENV SETUP
#############################################
log_info "========================================="
log_info "Step 2/4: Installing pyenv"
log_info "========================================="

# Install pyenv build dependencies
if [[ "$OS_FAMILY" == "ubuntu" ]] || [[ "$OS_FAMILY" == "debian" ]] || [[ "$OS_FAMILY" == "raspbian" ]]; then
    install_packages build-essential libssl-dev zlib1g-dev libbz2-dev \
        libreadline-dev libsqlite3-dev curl libncursesw5-dev xz-utils \
        tk-dev libxml2-dev libxmlsec1-dev libffi-dev liblzma-dev
elif [[ "$OS_FAMILY" == "fedora" ]]; then
    sudo dnf groupinstall -y "Development Tools"
    install_packages openssl-devel zlib-devel bzip2-devel readline-devel \
        sqlite-devel curl ncurses-devel xz-devel tk-devel libxml2-devel \
        xmlsec1-devel libffi-devel xz-devel
fi

# Install pyenv
if [[ ! -d "$USER_HOME/.pyenv" ]]; then
    log_info "Installing pyenv..."
    su - "$INSTALL_USER" -c "git clone --branch '$PYENV_VERSION' --depth=1 https://github.com/pyenv/pyenv.git '$USER_HOME/.pyenv'"
    log_success "pyenv installed"
else
    log_info "pyenv already installed, skipping"
fi
su - "$INSTALL_USER" -c "git -C '$USER_HOME/.pyenv' fetch --depth=1 origin tag '$PYENV_VERSION' && git -C '$USER_HOME/.pyenv' checkout --detach '$PYENV_VERSION'"

# Add pyenv to .zshrc
log_info "Configuring pyenv in .zshrc..."
if ! grep -q '^# BEGIN ANSIBLE MANAGED BLOCK - pyenv$' "$USER_HOME/.zshrc"; then
cat >> "$USER_HOME/.zshrc" <<'PYENV_EOF'

# BEGIN ANSIBLE MANAGED BLOCK - pyenv
# pyenv configuration
export PYENV_ROOT="$HOME/.pyenv"
export PATH="$PYENV_ROOT/bin:$PATH"
if command -v pyenv 1>/dev/null 2>&1; then
  eval "$(pyenv init -)"
fi
# END ANSIBLE MANAGED BLOCK - pyenv
PYENV_EOF
fi

chown "$INSTALL_USER:$INSTALL_USER" "$USER_HOME/.zshrc"

log_success "pyenv setup complete!"
echo ""

#############################################
# 3. HOMEBREW SETUP
#############################################
log_info "========================================="
log_info "Step 3/4: Installing Homebrew (Linux)"
log_info "========================================="

# Install Homebrew prerequisites
if [[ "$OS_FAMILY" == "ubuntu" ]] || [[ "$OS_FAMILY" == "debian" ]] || [[ "$OS_FAMILY" == "raspbian" ]]; then
    install_packages build-essential procps curl file git
elif [[ "$OS_FAMILY" == "fedora" ]]; then
    sudo dnf groupinstall -y "Development Tools"
    install_packages procps-ng curl file git
fi

# Install Homebrew
if [[ ! -f "$USER_HOME/.linuxbrew/bin/brew" ]]; then
    log_info "Installing Homebrew..."
    
    # Create directory structure
    mkdir -p "$USER_HOME/.linuxbrew"
    mkdir -p "$USER_HOME/.linuxbrew/Homebrew"
    chown -R "$INSTALL_USER:$INSTALL_USER" "$USER_HOME/.linuxbrew"
    
    # Clone Homebrew
    su - "$INSTALL_USER" -c "git clone https://github.com/Homebrew/brew '$USER_HOME/.linuxbrew/Homebrew'"
    su - "$INSTALL_USER" -c "git -C '$USER_HOME/.linuxbrew/Homebrew' checkout --detach '$HOMEBREW_VERSION'"
    
    # Create symlink
    mkdir -p "$USER_HOME/.linuxbrew/bin"
    ln -sf "$USER_HOME/.linuxbrew/Homebrew/bin/brew" "$USER_HOME/.linuxbrew/bin/brew"
    chown -R "$INSTALL_USER:$INSTALL_USER" "$USER_HOME/.linuxbrew"
    
    # Run brew update
    su - "$INSTALL_USER" -c "HOMEBREW_NO_AUTO_UPDATE=1 '$USER_HOME/.linuxbrew/bin/brew' --version"
    
    log_success "Homebrew installed"
else
    log_info "Homebrew already installed, skipping"
fi
su - "$INSTALL_USER" -c "git -C '$USER_HOME/.linuxbrew/Homebrew' fetch --depth=1 origin '$HOMEBREW_VERSION' && git -C '$USER_HOME/.linuxbrew/Homebrew' checkout --detach '$HOMEBREW_VERSION'"

# Add Homebrew to .zshrc
log_info "Configuring Homebrew in .zshrc..."
if ! grep -q '^# BEGIN ANSIBLE MANAGED BLOCK - Homebrew$' "$USER_HOME/.zshrc"; then
cat >> "$USER_HOME/.zshrc" <<'BREW_EOF'

# BEGIN ANSIBLE MANAGED BLOCK - Homebrew
# Homebrew
eval "$(~/.linuxbrew/bin/brew shellenv)"
# END ANSIBLE MANAGED BLOCK - Homebrew
BREW_EOF
fi

chown "$INSTALL_USER:$INSTALL_USER" "$USER_HOME/.zshrc"

log_success "Homebrew setup complete!"
echo ""

#############################################
# 4. NVM SETUP
#############################################
log_info "========================================="
log_info "Step 4/4: Installing nvm"
log_info "========================================="

# Install nvm prerequisites
if [[ "$OS_FAMILY" == "ubuntu" ]] || [[ "$OS_FAMILY" == "debian" ]] || [[ "$OS_FAMILY" == "raspbian" ]]; then
    install_packages curl build-essential libssl-dev
elif [[ "$OS_FAMILY" == "fedora" ]]; then
    sudo dnf groupinstall -y "Development Tools"
    install_packages curl openssl-devel
fi

# Install nvm
if [[ ! -f "$USER_HOME/.nvm/nvm.sh" ]]; then
    log_info "Installing nvm..."
    NVM_INSTALLER=$(mktemp)
    curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/$NVM_VERSION/install.sh" -o "$NVM_INSTALLER"
    verify_sha256 "$NVM_INSTALLER" "$NVM_INSTALL_SHA256"
    chmod 0755 "$NVM_INSTALLER"
    su - "$INSTALL_USER" -c "HOME='$USER_HOME' '$NVM_INSTALLER'"
    rm -f "$NVM_INSTALLER"
    log_success "nvm installed"
else
    log_info "nvm already installed, skipping"
fi
su - "$INSTALL_USER" -c "git -C '$USER_HOME/.nvm' fetch --depth=1 origin tag '$NVM_VERSION' && git -C '$USER_HOME/.nvm' checkout --detach '$NVM_VERSION'"

# Add nvm to .zshrc
log_info "Configuring nvm in .zshrc..."
if ! grep -q '^# BEGIN ANSIBLE MANAGED BLOCK - nvm$' "$USER_HOME/.zshrc"; then
cat >> "$USER_HOME/.zshrc" <<'NVM_EOF'

# BEGIN ANSIBLE MANAGED BLOCK - nvm
# nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion
# END ANSIBLE MANAGED BLOCK - nvm
NVM_EOF
fi

chown "$INSTALL_USER:$INSTALL_USER" "$USER_HOME/.zshrc"

# Install default Node.js version (LTS)
log_info "Installing Node.js $NODE_VERSION..."
su - "$INSTALL_USER" -c "
    export NVM_DIR=\"\$HOME/.nvm\"
    [ -s \"\$NVM_DIR/nvm.sh\" ] && \\. \"\$NVM_DIR/nvm.sh\"
    nvm install '$NODE_VERSION'
    nvm alias default '$NODE_VERSION'
    nvm use default
"

log_success "nvm setup complete!"
echo ""

#############################################
# INSTALLATION COMPLETE
#############################################
log_success "========================================="
log_success "✓ Installation Complete!"
log_success "========================================="
echo ""
log_info "Installed components:"
log_info "  ✓ Zsh with Oh My Zsh + Powerlevel10k theme"
log_info "  ✓ pyenv for Python version management"
log_info "  ✓ Homebrew package manager (Linux)"
log_info "  ✓ nvm and Node.js LTS"
echo ""
log_info "Installation locations:"
log_info "  - Zsh config: $USER_HOME/.zshrc"
log_info "  - Oh My Zsh: $USER_HOME/.oh-my-zsh"
log_info "  - pyenv: $USER_HOME/.pyenv"
log_info "  - Homebrew: $USER_HOME/.linuxbrew"
log_info "  - nvm: $USER_HOME/.nvm"
echo ""
log_info "Next steps:"
log_info "  1. Activate changes by running: exec zsh"
log_info "     OR logout and login again"
log_info "  2. Configure Powerlevel10k: p10k configure"
log_info "  3. Install Python versions:"
log_info "     pyenv install 3.12.0"
log_info "     pyenv global 3.12.0"
log_info "  4. Check installations:"
log_info "     zsh --version"
log_info "     pyenv --version"
log_info "     brew --version"
log_info "     nvm --version"
log_info "     node --version"
echo ""
log_success "Happy coding!"
log_success "========================================="
