# Ansible Linux Development Setup

## Project Overview

This project is a comprehensive Ansible playbook designed to automate the setup of a robust development environment on various Linux distributions. It targets developers who need a consistent, high-performance setup including modern shell tools, language version managers, and AI-powered coding assistants. It also features extensive support for NVIDIA GPUs, including drivers, Docker integration, and CUDA toolkits.

**Key Features:**

*   **Multi-OS Support:** Ubuntu, Debian, Fedora, Raspbian, and WSL2.
*   **Core Dev Tools:** Zsh (with Oh My Zsh & Powerlevel10k), pyenv, nvm, Homebrew.
*   **AI Integration:** Installs Cursor AI Editor, Claude Code CLI, Gemini CLI, and OpenAI Codex CLI.
*   **GPU Readiness:** Automates NVIDIA driver installation, CUDA setup, and NVIDIA Docker support.
*   **Local LLM Stack:** Optional setup for Ollama and Open WebUI.

## Architecture

The project follows a standard Ansible role-based architecture:

*   **`main.yml`:** The primary playbook that orchestrates the execution of roles. It defines the order of operations and handles high-level variables.
*   **`roles/`:** Contains the specific logic for each component:
    *   `init`: System validation and initial setup.
    *   `zsh_setup`: Shell configuration.
    *   `pyenv`, `nvm`, `homebrew`: Language and package managers.
    *   `coding_tools`: AI tool installation.
    *   `nvidia_driver`, `cuda`, `nvidia_docker`: GPU stack.
    *   `ollama_openwebui`: Local LLM server and UI.
*   **`group_vars/`:** Global configuration variables.
*   **`scripts/`:** Helper scripts for execution.

## Building and Running

### Prerequisites

*   A supported Linux distribution (Ubuntu, Debian, Fedora, Raspbian, or WSL2).
*   Git installed (`sudo apt install git` or equivalent).
*   Ansible installed (`sudo apt install ansible` or equivalent).

### Standard Installation

The easiest way to run the playbook is using the provided wrapper script:

```bash
# Make the script executable
chmod +x scripts/run-local.sh

# Run the full setup
./scripts/run-local.sh
```

### Custom Installation

You can customize the installation using flags with the script:

```bash
# Minimal install (dev tools only, no GPU/Docker/LLMs)
./scripts/run-local.sh --minimal

# Skip specific components
./scripts/run-local.sh --no-cuda --no-ollama
```

### Direct Ansible Usage

For advanced users, you can run `ansible-playbook` directly:

```bash
# Run with custom variables
ansible-playbook main.yml \
  -i "localhost," \
  -c local \
  -K \
  -e "with_cuda=false" \
  -e "with_docker=true"
```

**Key Variables:**
*   `with_zsh`: Install Zsh/Oh My Zsh (default: `true`)
*   `with_driver`: Install NVIDIA driver (default: `true`)
*   `with_cuda`: Install CUDA toolkit (default: `true`)
*   `with_docker`: Install Docker + NVIDIA toolkit (default: `true`)
*   `with_coding_tools`: Install AI tools (default: `true`)

## Development Conventions

*   **Idempotency:** Ensure all tasks are idempotent. Running the playbook multiple times should not break the system or duplicate configurations.
*   **Role Isolation:** Keep roles focused on a single responsibility (e.g., `nvm` only handles Node.js version management).
*   **Variable usage:** Use variables in `main.yml` to control the flow and in `defaults/main.yml` within roles for component-specific settings.
*   **OS Compatibility:** Check `ansible_os_family` or `ansible_distribution` when tasks differ between Debian and RedHat based systems.
*   **User Scope:** Most tools are installed to the user's home directory (`/home/$USER`) to avoid system-wide conflicts, except for system-level drivers and packages like Docker.

## Testing

Tests are primarily manual or strictly integration tests given the nature of system configuration.
*   Use the `--check` flag with ansible-playbook for a dry run: `ansible-playbook main.yml --check ...`
*   Validate GPU setup with `nvidia-smi` and `nvcc --version` after installation.
