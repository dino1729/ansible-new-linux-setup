# Architecture

This document describes the structure and design of the Linux Development Environment Setup playbook.

## Directory Structure

```
ansible-new-linux-setup/
├── main.yml                      # Main playbook entry point
├── ansible.cfg                   # Ansible configuration
├── requirements.yml              # Ansible Galaxy dependencies
├── README.md                     # User documentation
├── ARCHITECTURE.md               # This file
├── group_vars/
│   └── all/
│       └── os_compatibility.yml  # OS version matrix
├── roles/                        # Ansible roles
│   ├── init/                     # Initialize and validate environment
│   ├── zsh_setup/                # Install Zsh + Oh My Zsh
│   ├── pyenv/                    # Install pyenv
│   ├── homebrew/                 # Install Homebrew
│   ├── nvm/                      # Install nvm
│   ├── coding_tools/             # Install AI coding tools
│   ├── nvidia_driver/            # Install NVIDIA driver
│   ├── gpu_test/                 # Test GPU functionality
│   ├── nvidia_docker/            # Install Docker + NVIDIA toolkit
│   ├── cuda/                     # Install CUDA toolkit
│   └── ollama_openwebui/         # Install Ollama + Open WebUI
└── scripts/
    └── run-local.sh              # Convenience script for local execution
```

## Playbook Flow

### Overview

The playbook executes in 4 main phases:

1. **System Readiness** - Wait for system to be available
2. **Pre-flight Validation** - Check disk space, network, and APT locks
3. **Init Phase** - Validate OS and set up target user variable
4. **Main Installation** - Install all selected components in order
5. **Post-Configuration** - Configure access and groups
6. **Optional Reboot** - Reboot if requested
7. **Summary** - Display completion message

### Execution Order

Components are installed in this specific order for reliability:

```
1. Zsh Setup (creates base .zshrc)
   ↓
2. User Tools (append to .zshrc)
   - pyenv
   - Homebrew
   - nvm
   - AI Coding Tools
   ↓
3. NVIDIA Driver (if GPU present)
   ↓
4. GPU Test (validate driver)
   ↓
5. Docker + NVIDIA Toolkit
   ↓
6. Ollama + Open WebUI
   ↓
7. CUDA Toolkit (last, most complex)
```

### Why This Order?

- **Zsh first**: Creates `.zshrc` that other tools will append to
- **User tools early**: Fast, unlikely to fail, essential for development
- **GPU components last**: More complex, can fail without blocking user tools
- **CUDA last**: Large download, most complex, optional for many workflows

## Role Dependencies

### Dependency Graph

```
init (no dependencies)
  ↓
zsh_setup (requires: init)
  ↓
├── pyenv (requires: zsh_setup)
├── homebrew (requires: zsh_setup)
├── nvm (requires: zsh_setup)
└── coding_tools (requires: nvm)
  ↓
nvidia_driver (requires: init)
  ↓
gpu_test (requires: nvidia_driver)
  ↓
nvidia_docker (requires: nvidia_driver)
  ↓
ollama_openwebui (requires: nvidia_docker)
  ↓
cuda (requires: nvidia_driver)
```

### Role Descriptions

#### init
- **Purpose**: Environment validation and variable setup
- **Key Tasks**:
  - Validate OS distribution and version
  - Set `target_user` variable
  - Display compatibility information
- **Variables Set**: `target_user`, `os_is_tested_version`, `os_meets_minimum`

#### zsh_setup
- **Purpose**: Install and configure Zsh shell environment
- **Key Tasks**:
  - Install Zsh
  - Install Oh My Zsh framework
  - Install plugins (autosuggestions, syntax-highlighting)
  - Install Powerlevel10k theme
  - Change default shell to Zsh
- **Creates**: `~/.zshrc`, `~/.oh-my-zsh/`
- **Variables Required**: `zsh_user`

#### pyenv
- **Purpose**: Python version management
- **Key Tasks**:
  - Install build dependencies
  - Clone pyenv repository
  - Configure shell integration (`.zshrc` only)
- **Creates**: `~/.pyenv/`
- **Variables Required**: `pyenv_user`

#### homebrew
- **Purpose**: Install Homebrew package manager
- **Key Tasks**:
  - Install prerequisites
  - Clone Homebrew
  - Configure shell integration (`.zshrc` only)
- **Creates**: `~/.linuxbrew/`
- **Variables Required**: `homebrew_user`

#### nvm
- **Purpose**: Node.js version management
- **Key Tasks**:
  - Download and install nvm
  - Install default Node.js version
  - Configure shell integration (`.zshrc` only)
- **Creates**: `~/.nvm/`
- **Variables Required**: `nvm_user`, `nvm_version`, `nvm_default_node_version`

#### coding_tools
- **Purpose**: Install AI-powered coding tools
- **Key Tasks**:
  - Install Cursor AI Editor
  - Install Claude Code CLI (via npm)
  - Install Gemini CLI (via npm)
  - Install OpenAI Codex CLI (via npm)
- **Dependencies**: Requires nvm to be installed
- **Variables Required**: `coding_tools_user`

#### nvidia_driver
- **Purpose**: Install NVIDIA GPU driver
- **Key Tasks**:
  - Detect GPU and determine driver type (proprietary/open)
  - Auto-detect latest compatible driver
  - Install driver and nvtop
  - Handle firmware conflicts
- **Special Behavior**:
  - Skips on WSL2 (uses host driver)
  - Skips on Raspbian (no NVIDIA GPUs)
  - Auto-selects open kernel modules for Blackwell GPUs
- **Variables Required**: None (optional: `nvidia_driver_name`, `force_open_driver`)

#### gpu_test
- **Purpose**: Validate GPU driver installation
- **Key Tasks**:
  - Test nvidia-smi
  - Test nvtop
- **Dependencies**: nvidia_driver

#### nvidia_docker
- **Purpose**: Install Docker with NVIDIA Container Toolkit
- **Key Tasks**:
  - Install Docker CE
  - Install NVIDIA Container Toolkit
  - Add user to docker group
  - Create helper scripts
- **Variables Required**: `docker_user`

#### cuda
- **Purpose**: Install CUDA Toolkit
- **Key Tasks**:
  - Add NVIDIA CUDA repository
  - Install CUDA toolkit
  - Configure environment variables (`.zshrc` only)
- **Variables Required**: `cuda_user` (optional: `cuda_version`)

#### ollama_openwebui
- **Purpose**: Install local LLM stack
- **Key Tasks**:
  - Install Ollama service
  - Run Open WebUI Docker container
- **Dependencies**: nvidia_docker
- **Variables Required**: `ollama_user`

## Variable Hierarchy

### Variable Priority (highest to lowest)

1. **Command-line extra vars** (`-e` flag)
2. **Role defaults** (`roles/*/defaults/main.yml`)
3. **Group vars** (`group_vars/all/*.yml`)
4. **Playbook vars** (`main.yml`)

### Key Variables

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `target_user` | string | `ansible_user_id` | User to configure (set by init role) |
| `with_zsh` | boolean | `true` | Install Zsh |
| `with_pyenv` | boolean | `true` | Install pyenv |
| `with_homebrew` | boolean | `true` | Install Homebrew |
| `with_nvm` | boolean | `true` | Install nvm |
| `with_coding_tools` | boolean | `true` | Install AI coding tools |
| `with_driver` | boolean | `true` | Install NVIDIA driver |
| `with_docker` | boolean | `true` | Install Docker |
| `with_cuda` | boolean | `true` | Install CUDA |
| `with_ollama` | boolean | `true` | Install Ollama |
| `final_reboot` | boolean | `false` | Reboot after installation |
| `skip_os_validation` | boolean | `true` | Skip OS version checks |

### Variable Propagation

Variables flow through the playbook as follows:

```
CLI (-e flag)
  ↓
main.yml (validates and sets defaults)
  ↓
init role (creates target_user)
  ↓
other roles (receive *_user variables)
  ↓
tasks (use variables for configuration)
```

## OS Detection Logic

### Multi-OS Support Strategy

The playbook supports multiple Linux distributions through conditional package installation:

```yaml
# Example pattern used in roles
- name: Install packages (Debian/Ubuntu)
  ansible.builtin.apt:
    name: [package-list]
  when: ansible_os_family == "Debian"

- name: Install packages (Fedora)
  ansible.builtin.dnf:
    name: [package-list]
  when: ansible_os_family == "RedHat"
```

### OS Family Detection

Ansible automatically sets `ansible_os_family`:

- **Debian**: Ubuntu, Debian, Raspbian, WSL2 (Ubuntu/Debian)
- **RedHat**: Fedora, RHEL, CentOS, Rocky Linux

### WSL2 Detection

WSL2 is detected by checking the kernel version:

```yaml
- name: Check if running in WSL2
  ansible.builtin.set_fact:
    is_wsl: "{{ 'microsoft' in ansible_kernel | lower or 'wsl' in ansible_kernel | lower }}"
```

### OS-Specific Behavior

| Component | Ubuntu/Debian | Fedora | Raspbian | WSL2 |
|-----------|---------------|--------|----------|------|
| Package Install | apt | dnf | apt | apt |
| NVIDIA Driver | Yes | Yes | Skip | Skip (host driver) |
| CUDA | Yes | Limited | Skip | Yes |
| Docker | Yes | Yes | Yes | Yes |
| All User Tools | Yes | Yes | Yes | Yes |

### Supported OS Matrix

Defined in `group_vars/all/os_compatibility.yml`:

```yaml
supported_os:
  ubuntu:
    versions: ["22.04", "24.04", "25.10"]
    status: fully_tested
  debian:
    versions: ["11", "12"]
    status: supported
  fedora:
    versions: ["39", "40", "41"]
    status: supported
  raspbian:
    versions: ["latest"]
    status: supported
    gpu_support: false
```

## Shell Configuration Strategy

### Zsh-Only Approach

All shell configurations are added ONLY to `.zshrc`. This simplifies maintenance and ensures consistency.

**Why Zsh-only?**
- Zsh is the primary shell for this environment
- Reduces configuration drift between shells
- Simpler maintenance (single file to track)
- User explicitly wants Zsh as their shell

### Configuration Blocks

Each role adds its configuration using `blockinfile`:

```yaml
- name: Add tool to .zshrc
  ansible.builtin.blockinfile:
    path: "{{ user_home }}/.zshrc"
    marker: "# {mark} ANSIBLE MANAGED BLOCK - tool_name"
    block: |
      # Tool configuration
      export PATH="$HOME/.tool/bin:$PATH"
```

### Benefits of Blockinfile

- **Idempotent**: Re-running doesn't duplicate entries
- **Identifiable**: Clear markers show what was added by Ansible
- **Removable**: Blocks can be removed cleanly
- **Maintainable**: Each tool owns its block

### Configuration Order in .zshrc

1. Oh My Zsh configuration (base)
2. Homebrew initialization
3. pyenv initialization
4. nvm initialization
5. CUDA environment (if installed)

## Adding New Roles

### Role Creation Checklist

1. **Create role structure**:
   ```bash
   mkdir -p roles/my_role/{tasks,defaults,handlers}
   ```

2. **Define defaults** (`roles/my_role/defaults/main.yml`):
   ```yaml
   ---
   my_role_param: "default_value"
   ```

3. **Implement tasks** (`roles/my_role/tasks/main.yml`):
   ```yaml
   ---
   - name: Check required parameters
     ansible.builtin.assert:
       that:
         - my_role_user is defined
       fail_msg: "my_role_user must be set"

   - name: Install for Debian/Ubuntu
     ansible.builtin.apt:
       name: [packages]
     when: ansible_os_family == "Debian"

   - name: Install for Fedora
     ansible.builtin.dnf:
       name: [packages]
     when: ansible_os_family == "RedHat"

   - name: Configure .zshrc
     ansible.builtin.blockinfile:
       path: "{{ user_home }}/.zshrc"
       marker: "# {mark} ANSIBLE MANAGED BLOCK - my_role"
       block: |
         # My role configuration
         export MY_VAR="value"
   ```

4. **Add to main.yml**:
   ```yaml
   - role: my_role
     vars:
       my_role_user: "{{ target_user }}"
     when: with_my_role | default(true) | bool
   ```

5. **Update documentation**:
   - Add to README.md "What Gets Installed"
   - Add to this file's "Role Descriptions"
   - Add to dependency graph if needed

### Best Practices

1. **Always validate required variables**
   ```yaml
   - name: Check required parameters
     ansible.builtin.assert:
       that:
         - role_user is defined
         - role_user | length > 0
       fail_msg: "role_user must be set"
   ```

2. **Support multiple OSes**
   ```yaml
   - name: Install (Debian)
     apt: ...
     when: ansible_os_family == "Debian"

   - name: Install (RedHat)
     dnf: ...
     when: ansible_os_family == "RedHat"
   ```

3. **Use blockinfile for shell configs**
   - Provides idempotency
   - Makes changes traceable
   - Allows clean removal

4. **Add debug output**
   ```yaml
   - name: Display setup info
     ansible.builtin.debug:
       msg:
         - "Installing my_role"
         - "User: {{ role_user }}"
   ```

5. **Handle errors gracefully**
   ```yaml
   - name: Optional task
     command: might_fail
     failed_when: false
     ignore_errors: true
   ```

6. **Make tasks idempotent**
   - Check if already installed before installing
   - Use `creates` parameter for commands
   - Use `changed_when: false` for read-only operations

## Design Patterns

### Pattern: User Variable Propagation

```yaml
# main.yml
- role: my_role
  vars:
    my_role_user: "{{ target_user }}"

# roles/my_role/tasks/main.yml
- name: Get user home
  shell: "getent passwd {{ my_role_user }} | cut -d: -f6"
  register: user_home_output

- name: Set home variable
  set_fact:
    my_role_home: "{{ user_home_output.stdout }}"
```

### Pattern: Conditional Installation

```yaml
# Check if already installed
- name: Check if tool exists
  stat:
    path: "{{ tool_path }}"
  register: tool_check

# Install only if missing
- name: Install tool
  when: not tool_check.stat.exists
  block:
    - name: Download
      ...
    - name: Install
      ...
```

### Pattern: Multi-OS Package Installation

```yaml
- name: Install prerequisites (Debian)
  apt:
    name:
      - build-essential
      - curl
  when: ansible_os_family == "Debian"

- name: Install prerequisites (Fedora)
  dnf:
    name:
      - "@development-tools"
      - curl
  when: ansible_os_family == "RedHat"
```

## Security Considerations

1. **Sudo/Privilege Escalation**:
   - Main play runs with `become: true`
   - Individual tasks can drop privileges with `become: false`
   - User-specific operations run as `become_user: "{{ target_user }}"`

2. **Package Sources**:
   - Only install from official repositories
   - GPG keys verified for third-party repos (Docker, NVIDIA)
   - HTTPS used for all downloads

3. **File Permissions**:
   - User home files owned by user (not root)
   - Shell config files mode `0644`
   - Scripts mode `0755`

4. **API Keys**:
   - Never stored in playbook
   - User responsible for setting environment variables
   - Documentation provides instructions

## Performance Optimization

1. **Parallel Execution**:
   - Roles are independent where possible
   - apt/dnf caching enabled

2. **Download Caching**:
   - Package managers cache downloads
   - Git clones use `update: false` to skip re-cloning

3. **Idempotency**:
   - Re-running is fast (skips already installed components)
   - Check-before-install pattern used throughout

## Testing Strategy

### Manual Testing Checklist

Test on each supported OS:

- [ ] Fresh installation works
- [ ] Re-running playbook is idempotent
- [ ] All tools accessible in PATH
- [ ] Zsh is default shell
- [ ] NVIDIA driver works (if GPU present)
- [ ] Docker works (can run containers)
- [ ] CUDA works (nvcc available)

### Test Commands

```bash
# Verify installations
zsh --version
pyenv --version
brew --version
nvm --version
node --version
cursor --version
nvidia-smi (if GPU)
nvcc --version (if CUDA)
docker --version
docker ps

# Verify PATH
which pyenv
which nvm
which brew
which cursor

# Verify shell
echo $SHELL  # should be /bin/zsh
```

## Maintenance

### Updating Component Versions

1. **CUDA Version**:
   - Update `cuda_version` in `roles/cuda/defaults/main.yml`
   - Update `cuda_keyring_url` if repository changes

2. **Node.js Default**:
   - Update `nvm_default_node_version` in `roles/nvm/defaults/main.yml`

3. **OS Support**:
   - Add new versions to `group_vars/all/os_compatibility.yml`
   - Test on new version
   - Update README.md

### Adding New Tools

1. Create new role following "Adding New Roles" section
2. Add to dependency graph
3. Choose installation order (before/after existing roles)
4. Update documentation
5. Add toggle variable (`with_my_tool`)

---

## Troubleshooting Development

### Debugging Ansible

```bash
# Verbose output
ansible-playbook main.yml -i "localhost," -c local -K -v

# Very verbose
ansible-playbook main.yml -i "localhost," -c local -K -vvv

# Check syntax
ansible-playbook main.yml --syntax-check

# Dry run
ansible-playbook main.yml -i "localhost," -c local -K --check
```

### Common Development Issues

1. **Variable not defined**:
   - Check variable name spelling
   - Ensure variable passed to role in main.yml
   - Verify defaults exist in role

2. **Task not idempotent**:
   - Add `changed_when: false` for read-only commands
   - Use `creates` parameter for file operations
   - Check if item exists before creating

3. **OS-specific failure**:
   - Add `when: ansible_os_family == "..."` conditionals
   - Test on all supported OSes
   - Check package names differ between distributions

---

## Future Enhancements

Potential improvements for future versions:

1. **CI/CD Integration**:
   - Automated testing on multiple OSes
   - GitHub Actions workflow

2. **More Tools**:
   - rustup (Rust version manager)
   - sdkman (Java/Kotlin/Scala)
   - tfenv (Terraform version manager)

3. **Container Support**:
   - Podman as Docker alternative
   - LXD/LXC containers

4. **Remote Execution**:
   - Better support for configuring remote machines
   - SSH key management

5. **Configuration Profiles**:
   - Predefined profiles (minimal, full, gpu-dev, web-dev)
   - Profile selection in run script

---

Last Updated: 2025-12-02
