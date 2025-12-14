# Linux Development Environment Setup

A comprehensive Ansible playbook for setting up a complete development environment on Linux systems. Supports multiple distributions and provides optional GPU/CUDA support.

## Quick Start

```bash
# Install Ansible (see detailed instructions below)
# Clone this repository
git clone <your-repo-url>
cd ansible-new-linux-setup

# Run the playbook
./scripts/run-local.sh
```

## Supported Operating Systems

| OS | Version | Package Manager | Status |
|----|---------|-----------------|--------|
| Ubuntu | 22.04, 24.04, 25.10 | apt | Fully Tested |
| Debian | 11, 12 | apt | Supported |
| Fedora | 39, 40, 41 | dnf | Supported |
| Raspbian | Latest | apt | Supported |
| WSL2 | Ubuntu/Debian | apt | Supported |

## What Gets Installed

### Core Development Tools (Always Installed)
- **Zsh** with Oh My Zsh framework
  - Powerlevel10k theme
  - zsh-autosuggestions plugin
  - zsh-syntax-highlighting plugin
- **pyenv** - Python version management
- **nvm** - Node.js version management
- **Homebrew** (Linux) - Package manager
- **AI Coding Tools**
  - Cursor AI Editor
  - Claude Code CLI
  - Gemini CLI
  - OpenAI Codex CLI

### Optional Components

#### NVIDIA GPU Support (Optional)
- **NVIDIA Driver** (auto-detects latest compatible version)
- **nvtop** - GPU monitoring tool
- **Docker** - Standard Docker Engine, or with NVIDIA Container Toolkit if driver is enabled
- **CUDA Toolkit** (configurable version)

#### LLM Stack (Optional)
- **Ollama** - Local LLM inference server (works with or without GPU)
- **Open WebUI** - Web interface for Ollama

All tools are installed to `/home/$USER` (user home directory).

---

## Installation Guide

### For Memory-Constrained Systems (Raspberry Pi Zero, etc.)

If you have limited memory (< 512MB) and Ansible itself fails to run, use the standalone shell script instead:

```bash
# Clone the repository
git clone <your-repo-url>
cd ansible-new-linux-setup

# Make the script executable
chmod +x scripts/minimal-install.sh

# Run the minimal install script (requires sudo)
sudo ./scripts/minimal-install.sh
```

**What it installs**: Zsh + Oh My Zsh, pyenv, Homebrew, nvm (no Ansible required)

**Skip the rest of this guide** if you used `minimal-install.sh` - you're done!

---

### Step 1: Install Ansible

#### Debian/Ubuntu/WSL2

```bash
# Update package lists
sudo apt update

# Install Ansible
sudo apt install -y ansible

# Verify installation
ansible --version
```

#### Fedora

```bash
# Install Ansible
sudo dnf install -y ansible

# Verify installation
ansible --version
```

#### Raspbian (Raspberry Pi OS)

```bash
# Update package lists
sudo apt update

# Install Ansible
sudo apt install -y ansible

# Verify installation
ansible --version
```

### Step 2: Clone This Repository

```bash
# Clone the repository
git clone <your-repo-url>
cd ansible-new-linux-setup

# Make the run script executable
chmod +x scripts/run-local.sh
```

### Step 3: Run the Playbook

Choose the installation command based on your hardware and needs. Simply copy-paste the appropriate command.

---

## 📋 Hardware-Specific Installation Commands

### 🖥️ System with NVIDIA GPU (Desktop/Laptop)

**Full GPU Setup with AI Stack**
```bash
# Installs: Dev tools + NVIDIA driver + Docker with GPU support + CUDA + Ollama
./scripts/run-local.sh
```

**GPU Development with Full Stack**
```bash
# Installs: Dev tools + NVIDIA driver + Docker with GPU support + CUDA + Ollama
./scripts/run-local.sh
```

**GPU + Docker Only (no CUDA)**
```bash
# Installs: Dev tools + NVIDIA driver + Docker with GPU support + Ollama
# Skips: CUDA toolkit
./scripts/run-local.sh --no-cuda
```

**GPU Driver Only (minimal GPU setup)**
```bash
# Installs: Dev tools + NVIDIA driver
# Skips: Docker, CUDA, Ollama (Ollama requires Docker)
ansible-playbook main.yml -i "localhost," -c local \
  -e "with_docker=false" \
  -e "with_cuda=false" \
  -K
```

---

### 💻 System WITHOUT NVIDIA GPU (CPU-only)

**Full Development Environment (no GPU)**
```bash
# Installs: Dev tools + Docker (standard, no GPU support) + Ollama (CPU mode)
# Skips: NVIDIA driver, CUDA
ansible-playbook main.yml -i "localhost," -c local \
  -e "with_driver=false" \
  -e "with_cuda=false" \
  -K
```

**Minimal Development Tools Only**
```bash
# Installs: Zsh, pyenv, nvm, Homebrew, AI coding tools
# Skips: NVIDIA driver, Docker, CUDA, Ollama
./scripts/run-local.sh --minimal
```

**Dev Tools + Docker (no GPU)**
```bash
# Installs: Dev tools + Docker (standard) + Ollama (CPU mode)
# Skips: NVIDIA driver, CUDA
ansible-playbook main.yml -i "localhost," -c local \
  -e "with_driver=false" \
  -e "with_cuda=false" \
  -K
```

---

### 🪟 WSL2 (Windows Subsystem for Linux)

**WSL2 Full Setup (uses Windows host GPU driver)**
```bash
# Installs: Dev tools + Docker + CUDA + Ollama (GPU-accelerated via Windows host driver)
# Skips: NVIDIA driver (uses Windows host driver)
# Note: GPU access works through Windows host driver
ansible-playbook main.yml -i "localhost," -c local \
  -e "with_driver=false" \
  -K
```

**WSL2 Development Only (no GPU)**
```bash
# Installs: Dev tools only
# Skips: NVIDIA driver, Docker, CUDA, Ollama
./scripts/run-local.sh --minimal
```

**WSL2 with Docker (no GPU support)**
```bash
# Installs: Dev tools + Docker (standard) + Ollama (CPU mode)
# Skips: NVIDIA driver, CUDA
ansible-playbook main.yml -i "localhost," -c local \
  -e "with_driver=false" \
  -e "with_cuda=false" \
  -K
```

---

### 🥧 Raspberry Pi (Raspbian/Raspberry Pi OS)

**Raspberry Pi Full Setup**
```bash
# Installs: Dev tools + Docker + Ollama (CPU mode)
# Skips: NVIDIA driver (not applicable), CUDA
ansible-playbook main.yml -i "localhost," -c local \
  -e "with_driver=false" \
  -e "with_cuda=false" \
  -K
```

**Raspberry Pi Minimal**
```bash
# Installs: Dev tools only
./scripts/run-local.sh --minimal
```

**Raspberry Pi Zero / Memory-Constrained Systems**
```bash
# For systems with limited memory where Ansible itself may fail
# Direct shell script installation (no Ansible required)
# Installs: Zsh + Oh My Zsh, pyenv, Homebrew, nvm
sudo ./scripts/minimal-install.sh
```

> **Note**: The `minimal-install.sh` script is designed for systems like Raspberry Pi Zero where Ansible itself may consume too much memory. It provides equivalent functionality to the minimal Ansible installation without requiring Ansible to be installed.

---

### 🔧 Custom/Advanced Configurations

**Docker + Ollama (no GPU)**
```bash
# Installs: Dev tools + Docker + Ollama (CPU-only mode)
# Skips: NVIDIA driver, CUDA
ansible-playbook main.yml -i "localhost," -c local \
  -e "with_driver=false" \
  -e "with_cuda=false" \
  -K
```

**Full GPU Stack**
```bash
# Installs: Dev tools + NVIDIA driver + Docker + CUDA + Ollama
./scripts/run-local.sh
```

**Selective Component Installation**
```bash
# Full customization - mix and match as needed
ansible-playbook main.yml -i "localhost," -c local \
  -e "with_zsh=true" \
  -e "with_pyenv=true" \
  -e "with_homebrew=true" \
  -e "with_nvm=true" \
  -e "with_coding_tools=true" \
  -e "with_driver=false" \
  -e "with_docker=true" \
  -e "with_cuda=false" \
  -e "with_ollama=true" \
  -K
```

---

## 📊 Quick Reference Table

| Hardware | Command | What Gets Installed |
|----------|---------|-------------------|
| **NVIDIA GPU Desktop/Laptop** | `./scripts/run-local.sh` | Dev tools + GPU driver + Docker (GPU) + CUDA + Ollama |
| **CPU-only System** | `ansible-playbook main.yml -i "localhost," -c local -e "with_driver=false with_cuda=false" -K` | Dev tools + Docker + Ollama (CPU mode) |
| **WSL2 (with GPU)** | `ansible-playbook main.yml -i "localhost," -c local -e "with_driver=false" -K` | Dev tools + Docker + CUDA + Ollama (GPU via Windows) |
| **WSL2 (no GPU)** | `ansible-playbook main.yml -i "localhost," -c local -e "with_driver=false with_cuda=false" -K` | Dev tools + Docker + Ollama (CPU mode) |
| **Raspberry Pi** | `ansible-playbook main.yml -i "localhost," -c local -e "with_driver=false with_cuda=false" -K` | Dev tools + Docker + Ollama (CPU mode) |
| **Raspberry Pi Zero / Low Memory** | `sudo ./scripts/minimal-install.sh` | Dev tools only (no Ansible required) |
| **Minimal (any system)** | `./scripts/run-local.sh --minimal` | Dev tools only |

---

## ⚙️ What Each Component Does

- **Dev Tools**: Zsh + Oh My Zsh, pyenv, nvm, Homebrew, AI coding tools (always recommended)
- **NVIDIA Driver**: Required for GPU acceleration (only for systems with NVIDIA GPU)
- **Docker**: Container platform - installs standard Docker OR Docker with NVIDIA toolkit (if driver enabled)
- **CUDA Toolkit**: Development tools for GPU programming (requires NVIDIA GPU)
- **Ollama + Open WebUI**: Local LLM server with web interface (requires Docker, works with or without GPU)

---

## Configuration Options

### Available Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `with_zsh` | `true` | Install Zsh with Oh My Zsh |
| `with_pyenv` | `true` | Install pyenv |
| `with_homebrew` | `true` | Install Homebrew |
| `with_nvm` | `true` | Install nvm |
| `with_coding_tools` | `true` | Install AI coding tools |
| `with_driver` | `true` | Install NVIDIA driver |
| `with_docker` | `true` | Install Docker (adds NVIDIA toolkit if `with_driver=true`) |
| `with_cuda` | `true` | Install CUDA toolkit |
| `with_ollama` | `true` | Install Ollama + Open WebUI |
| `final_reboot` | `false` | Reboot after installation |

### Override Examples

```bash
# Install everything except CUDA
ansible-playbook main.yml -i "localhost," -c local -e "with_cuda=false" -K

# Install only Zsh and pyenv
ansible-playbook main.yml -i "localhost," -c local \
  -e "with_homebrew=false" \
  -e "with_nvm=false" \
  -e "with_coding_tools=false" \
  -e "with_driver=false" \
  -e "with_docker=false" \
  -e "with_cuda=false" \
  -e "with_ollama=false" \
  -K
```

---

## NVIDIA GPU Support

### When to Enable

Enable NVIDIA GPU support if:
- You have an NVIDIA GPU installed
- You need GPU acceleration for ML/AI workloads
- You want to use Docker containers with GPU support

### When to Skip

Skip NVIDIA GPU support if:
- Running on WSL2 (use Windows host driver instead)
- No NVIDIA GPU present
- Running on Raspberry Pi
- Only need CPU-based development

### WSL2 Considerations

**Important**: WSL2 uses the Windows host's NVIDIA driver. You should:

1. Install NVIDIA driver on Windows host
2. Skip driver installation in WSL2: `--no-driver`
3. You can still install CUDA toolkit in WSL2: `--with-cuda --no-driver`

```bash
# WSL2 recommended setup
./scripts/run-local.sh --no-driver
```

### Supported GPUs

This playbook auto-detects and installs the appropriate driver for:
- GeForce RTX series (20, 30, 40, 50)
- NVIDIA Quadro/RTX professional cards
- NVIDIA Tesla data center GPUs
- Blackwell architecture (uses open kernel modules automatically)

### CUDA Versions

Default CUDA versions by OS:
- Ubuntu 25.10: CUDA 13.0.0
- Ubuntu 24.04: CUDA 12.6.0
- Debian 12: CUDA 12.6.0

Override with:
```bash
ansible-playbook main.yml -i "localhost," -c local -e "cuda_version=12.6.0" -K
```

### Testing GPU Setup

```bash
# Test NVIDIA driver
nvidia-smi

# Test CUDA
nvcc --version

# Test Docker GPU support
docker run --rm --gpus all nvidia/cuda:12.6.0-base-ubuntu22.04 nvidia-smi

# Monitor GPU usage
nvtop
```

---

## Post-Installation

### 1. Activate Changes

After installation completes:

```bash
# Option 1: Log out and log back in (recommended)
# This activates all group memberships and shell changes

# Option 2: Reload shell configuration
exec zsh

# Option 3: For Docker group only
newgrp docker
```

### 2. Configure Powerlevel10k Theme

The first time you open a new terminal with Zsh:

```bash
# Run the configuration wizard
p10k configure
```

Follow the prompts to customize your terminal appearance.

### 3. Install Python Versions

```bash
# List available Python versions
pyenv install --list

# Install specific versions
pyenv install 3.11.0
pyenv install 3.12.0

# Set global default
pyenv global 3.12.0

# Verify
python --version
```

### 4. Install Node.js Versions

```bash
# List available Node versions
nvm ls-remote

# Install LTS version
nvm install --lts

# Install specific version
nvm install 20.10.0

# Set default
nvm alias default 20.10.0

# Verify
node --version
npm --version
```

### 5. Configure AI Coding Tools

#### Claude Code

```bash
# Set API key
export ANTHROPIC_API_KEY=your_api_key_here

# Add to ~/.zshrc for persistence
echo 'export ANTHROPIC_API_KEY=your_api_key_here' >> ~/.zshrc

# Use Claude Code
claude-code <command>
```

#### Gemini CLI

```bash
# Set API key
export GOOGLE_API_KEY=your_api_key_here

# Add to ~/.zshrc
echo 'export GOOGLE_API_KEY=your_api_key_here' >> ~/.zshrc

# Use Gemini
gemini <command>
```

#### OpenAI Codex

```bash
# Set API key
export OPENAI_API_KEY=your_api_key_here

# Add to ~/.zshrc
echo 'export OPENAI_API_KEY=your_api_key_here' >> ~/.zshrc

# Use Codex
codex <command>
```

#### Cursor AI

```bash
# Launch Cursor
cursor

# Or open a specific directory
cursor /path/to/project
```

### 6. Use Ollama (if installed)

```bash
# Check Ollama status
systemctl status ollama

# Access Open WebUI in browser
# http://localhost:3000 (or your server IP:3000)

# Pull models using the helper script:

# For systems with 8GB+ RAM (desktops, laptops)
~/pull-ollama-models.sh

# For systems with 4GB+ RAM (quick mode)
~/pull-ollama-models.sh --quick

# For Raspberry Pi / low-resource systems (2GB+ RAM)
~/pull-ollama-models.sh --low-resource

# Pull and test models
~/pull-ollama-models.sh --test

# Manual model management
ollama list                    # List installed models
ollama pull tinyllama:1.1b     # Pull a specific model
ollama run tinyllama:1.1b      # Run a model
ollama rm llama2               # Remove a model
```

#### Recommended Models by Hardware

**Desktop/Laptop (16GB+ RAM):**
- `llama3.1:8b` - Meta's latest general purpose
- `qwen2.5:7b` - Excellent reasoning and analysis
- `qwen2.5:14b` - Advanced reasoning (needs 12GB+)

**Desktop/Laptop (8GB RAM):**
- `llama3.1:8b` - Meta's versatile model
- `qwen2.5:7b` - Balanced performance
- `mistral:7b` - Fast coding and inference

**Raspberry Pi 5 (8GB):**
- `llama3.2:3b` - Enhanced capabilities
- `phi3:3.8b` - Compact reasoning
- `openthinker:7b` - Open-source reasoning

**Raspberry Pi 4/5 (4GB):**
- `gemma3:270m` - Ultra-lightweight, 32K context
- `gemma3:1b` - Google Gemini-based
- `llama3.2:1b` - Meta's edge-optimized model

#### Complete Model Reference (Latest 2025 Models)

| Model | Size | RAM Needed | Best For | Hardware |
|-------|------|------------|----------|----------|
| **gemma3:270m** | 400MB | 2GB+ | Ultra-light, 32K context, 140+ languages | Raspberry Pi 4+ |
| **gemma3:1b** | 800MB | 2GB+ | Gemini-based, efficient general purpose | Raspberry Pi 4+ |
| **llama3.2:1b** | 800MB | 2GB+ | Meta's edge model, fast responses | Raspberry Pi 4+ |
| **smollm2:1.7b** | 1GB | 2GB+ | Hugging Face efficient model | Raspberry Pi 4+ |
| **llama3.2:3b** | 2GB | 3GB+ | Enhanced capabilities, good balance | Raspberry Pi 5 |
| **phi3:3.8b** | 2.3GB | 3GB+ | Microsoft's compact reasoning | Raspberry Pi 5 |
| **mistral:7b** | 4.5GB | 6GB+ | Fast coding, efficient inference | Desktop 8GB+ |
| **openthinker:7b** | 4.5GB | 6GB+ | Open-source reasoning model | Raspberry Pi 5 8GB |
| **qwen2.5:7b** | 5GB | 6GB+ | Excellent reasoning and analysis | Desktop 8GB+ |
| **llama3.1:8b** | 5GB | 6GB+ | Meta's latest, strong general purpose | Desktop 8GB+ |
| **qwen2.5:14b** | 9GB | 12GB+ | Advanced reasoning and analysis | Desktop 16GB+ |
| **llama3.3:70b** | 40GB | 64GB+ | Most capable, enterprise-level | Server 64GB+ |

**Usage Tips:**
- **New in 2025:** Latest models include Llama 3.3, Qwen 2.5, Gemma 3, and more
- Start with the smallest model for your hardware (e.g., `gemma3:270m` for Pi 4)
- Use `--low-resource` mode on Raspberry Pi for optimized model selection
- Raspberry Pi 4 users: Stick to models under 2GB (270M-1B params)
- Raspberry Pi 5 users: Can handle up to 7B params with 8GB RAM
- Close other applications before running larger models
- Monitor RAM usage with `htop` or `free -h`
- All models support offline operation after initial download

---

## Troubleshooting

### Common Issues

#### 1. Permission Denied Errors

**Problem**: `docker: permission denied` or similar errors

**Solution**:
```bash
# Activate docker group
newgrp docker

# Or log out and log back in
```

#### 2. Ansible Not Found

**Problem**: `ansible-playbook: command not found`

**Solution**:
```bash
# Debian/Ubuntu/WSL2
sudo apt update && sudo apt install -y ansible

# Fedora
sudo dnf install -y ansible
```

#### 3. NVIDIA Driver Not Loading

**Problem**: `nvidia-smi` fails after installation

**Solution**:
```bash
# Reboot the system
sudo reboot

# After reboot, verify
nvidia-smi
```

#### 4. WSL2 GPU Not Working

**Problem**: Cannot access GPU in WSL2

**Solution**:
1. Ensure NVIDIA driver installed on Windows host
2. Update WSL2 kernel: `wsl --update`
3. Don't install NVIDIA driver in WSL2, only CUDA
4. Use: `./scripts/run-local.sh --no-driver`

#### 5. Disk Space Issues

**Problem**: Installation fails due to insufficient space

**Solution**:
```bash
# Check available space (need at least 10GB)
df -h

# Clean up if needed
sudo apt clean  # Debian/Ubuntu
sudo dnf clean all  # Fedora
```

#### 6. APT Lock Errors

**Problem**: `Could not get lock /var/lib/dpkg/lock`

**Solution**:
```bash
# Wait for other package managers to finish
# Or kill the process if stuck
sudo killall apt apt-get
sudo dpkg --configure -a
```

#### 7. Zsh Not Default Shell

**Problem**: Still using bash after installation

**Solution**:
```bash
# Manually change shell
chsh -s $(which zsh)

# Log out and log back in
```

#### 8. pyenv/nvm Not in PATH

**Problem**: `pyenv: command not found`

**Solution**:
```bash
# Reload zsh configuration
source ~/.zshrc

# Or restart terminal
exec zsh
```

### Getting Help

If you encounter issues not covered here:

1. Check the installation logs in `/tmp/run-local-setup-*.log`
2. Review [ARCHITECTURE.md](ARCHITECTURE.md) for system design
3. Open an issue in the repository with:
   - Your OS and version
   - Full error message
   - Installation log file
   - Output of `ansible --version`

---

## Uninstallation

To remove installed components:

### Remove Tools (Manual)

```bash
# Remove Oh My Zsh
rm -rf ~/.oh-my-zsh

# Remove pyenv
rm -rf ~/.pyenv

# Remove nvm
rm -rf ~/.nvm

# Remove Homebrew
/home/$USER/.linuxbrew/bin/brew uninstall --force --zap $(brew list)
rm -rf /home/$USER/.linuxbrew

# Remove Cursor
rm -rf ~/.cursor
```

### Remove NVIDIA Components (Debian/Ubuntu)

```bash
# Remove NVIDIA driver
sudo apt remove --purge '^nvidia-.*' -y
sudo apt autoremove -y

# Remove CUDA
sudo apt remove --purge 'cuda-*' -y

# Remove Docker
sudo apt remove --purge docker-ce docker-ce-cli containerd.io -y
```

### Restore Bash as Default Shell

```bash
chsh -s /bin/bash
```

---

## Contributing

Contributions are welcome! Please:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test on multiple OS distributions
5. Submit a pull request

---

## License

[Specify your license here]

---

## Acknowledgments

- Oh My Zsh community
- Powerlevel10k theme
- Ansible community
- NVIDIA CUDA team

---

## Version History

### v2.0.0 (Current)
- Refactored for generic Linux distributions
- Added multi-OS support (Debian, Fedora, Raspbian, WSL2)
- Simplified user management (runs as current user)
- Zsh-only configuration
- Improved documentation

### v1.0.0 (Previous - Internal)
- Initial release for specific use case
