# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Overview

This is an Ansible playbook that sets up a complete Linux development environment with optional GPU/CUDA support. It's designed to be OS-agnostic and user-friendly, supporting Ubuntu, Debian, Fedora, Raspbian, and WSL2.

## Running the Playbook

```bash
# Full installation (all components)
./scripts/run-local.sh

# Minimal installation (dev tools only, no GPU)
./scripts/run-local.sh --minimal

# Skip specific components
./scripts/run-local.sh --no-cuda      # Skip CUDA toolkit
./scripts/run-local.sh --no-driver    # Skip NVIDIA driver (for WSL2)
./scripts/run-local.sh --no-docker    # Skip Docker
./scripts/run-local.sh --no-ollama    # Skip Ollama + Open WebUI

# Direct ansible-playbook invocation
ansible-playbook main.yml -i "localhost," -c local -e "with_cuda=false" -K

# Test syntax without running
ansible-playbook main.yml --syntax-check

# Dry run (check mode)
ansible-playbook main.yml -i "localhost," -c local -K --check
```

**Important**: The playbook installs all tools to `/home/$USER` and configures only `~/.zshrc` (Zsh-only, no bash/profile).

## Architecture Principles

### Execution Order Strategy
The playbook installs components from **easy-to-complex** to ensure development tools work even if GPU setup fails:

1. **Zsh setup** (MUST be first - creates base `.zshrc`)
2. **User tools** (pyenv, homebrew, nvm, coding_tools - append to `.zshrc`)
3. **GPU stack** (nvidia_driver → gpu_test → nvidia_docker → ollama → cuda)

### Variable Propagation
All roles receive a `*_user` variable that references `target_user`:
```yaml
# main.yml
- role: pyenv
  vars:
    pyenv_user: "{{ target_user }}"  # Set by init role to ansible_user_id
```

### Shell Configuration Pattern
**Critical**: All shell configurations go to `.zshrc` ONLY using `blockinfile`:
```yaml
- name: Add tool to .zshrc
  ansible.builtin.blockinfile:
    path: "{{ user_home }}/.zshrc"
    marker: "# {mark} ANSIBLE MANAGED BLOCK - tool_name"
    block: |
      # Tool configuration
      export PATH="$HOME/.tool/bin:$PATH"
```

Never add to `.bashrc` or `.profile`. This is a deliberate design decision.

### Multi-OS Support Pattern
Every role that installs system packages must handle both apt and dnf:
```yaml
- name: Install packages (Debian/Ubuntu)
  ansible.builtin.apt:
    name: [packages]
  when: ansible_os_family == "Debian"

- name: Install packages (Fedora)
  ansible.builtin.dnf:
    name: [packages]
  when: ansible_os_family == "RedHat"
```

### WSL2 and Raspbian Special Handling
- **WSL2**: NVIDIA driver automatically skipped (uses Windows host driver), but CUDA can be installed
- **Raspbian**: All GPU roles automatically skipped (no NVIDIA hardware)
- Detection: `is_wsl` fact set in init role by checking for "microsoft" or "WSL" in kernel name

## Key Files and Their Purpose

### Core Playbook
- `main.yml` - Main playbook entry point with 7 plays (validation, init, main, reboot, summary)
- `ansible.cfg` - Ansible configuration (inventory, retry, etc.)
- `requirements.yml` - Ansible Galaxy dependencies

### Critical Variables
- `group_vars/all/os_compatibility.yml` - OS compatibility matrix, CUDA version mappings, feature support
- `roles/init/defaults/main.yml` - Ubuntu version constraints

### Role Structure
Each role follows standard Ansible structure:
```
roles/role_name/
├── tasks/main.yml      # Main task list
├── defaults/main.yml   # Default variables (optional)
└── handlers/main.yml   # Handlers (optional, e.g., nvidia_driver has reboot handler)
```

## Common Development Tasks

### Adding a New Tool/Role

1. Create role structure:
```bash
mkdir -p roles/new_tool/{tasks,defaults}
```

2. Define tasks (`roles/new_tool/tasks/main.yml`):
```yaml
- name: Check required parameters
  ansible.builtin.assert:
    that:
      - new_tool_user is defined
    fail_msg: "new_tool_user must be set"

- name: Install (Debian/Ubuntu)
  ansible.builtin.apt:
    name: [packages]
  when: ansible_os_family == "Debian"

- name: Install (Fedora)
  ansible.builtin.dnf:
    name: [packages]
  when: ansible_os_family == "RedHat"

- name: Configure .zshrc
  ansible.builtin.blockinfile:
    path: "{{ user_home }}/.zshrc"
    marker: "# {mark} ANSIBLE MANAGED BLOCK - new_tool"
    block: |
      export NEW_TOOL_PATH="$HOME/.new_tool"
```

3. Add to `main.yml` in the appropriate order:
```yaml
- role: new_tool
  vars:
    new_tool_user: "{{ target_user }}"
  when: with_new_tool | default(true) | bool
```

4. Update documentation in README.md and ARCHITECTURE.md

### Modifying Installation Order

**Warning**: Changing order has consequences. Rules:
- Zsh setup MUST be first (creates `.zshrc`)
- User tools should come before GPU tools
- GPU tools have dependencies: driver → docker → cuda/ollama
- CUDA should be last (large download, most complex)

To change order, edit the `roles:` section in the "Main" play in `main.yml`.

### Adding OS Support

1. Update `group_vars/all/os_compatibility.yml`:
```yaml
supported_distributions:
  newos:
    description: "Description"
    package_manager: "pkg_manager"
    tested_versions: ["1.0"]
    min_version: "1.0"
    gpu_support: true/false
```

2. Add package manager conditionals in affected roles:
```yaml
when: ansible_os_family == "NewOSFamily"
```

3. Update OS validation in `roles/init/tasks/main.yml`

### Debugging Ansible Execution

```bash
# Verbose output
ansible-playbook main.yml -i "localhost," -c local -K -v

# Very verbose (connection debug)
ansible-playbook main.yml -i "localhost," -c local -K -vvv

# Check what would change
ansible-playbook main.yml -i "localhost," -c local -K --check --diff

# View logs (created by run-local.sh)
ls -lt /tmp/linux-dev-setup-*.log | head -1 | awk '{print $9}' | xargs cat
```

## Important Implementation Details

### User Variable Pattern
Every role uses a `<role>_user` variable. The `init` role creates `target_user` from `ansible_user_id`. This replaces the old Colossus-specific `colossus_local_user` pattern.

### Idempotency
The playbook is fully idempotent:
- Roles check if tools are already installed before installing
- `blockinfile` ensures `.zshrc` entries aren't duplicated
- Re-running is safe and will skip already-completed tasks

### Error Handling Strategy
- System packages: Install with retries (3 attempts, 10s delay)
- Git clones: Use `update: false` to skip if already exists
- GPU roles: Can fail without blocking user tool installation (by design)
- `run-local.sh`: Comprehensive logging to `/tmp/` for troubleshooting

### Special Cases to Remember

1. **WSL2 Detection**: Uses kernel name check in `roles/init/tasks/main.yml`, sets `is_wsl` fact
2. **Raspbian**: Detected by `ansible_distribution == "Raspbian"`
3. **CUDA Version Selection**: Mapped by OS version in `group_vars/all/os_compatibility.yml`
4. **Docker Group**: User added to docker group but requires logout/login to activate
5. **NVIDIA Driver**: Auto-detects latest compatible version, supports both proprietary and open kernel modules

### File Locations (User Installations)
All tools install to user home directory:
- Zsh: `~/.oh-my-zsh/`
- pyenv: `~/.pyenv/`
- nvm: `~/.nvm/`
- Homebrew: `~/.linuxbrew/`
- Cursor: `~/.cursor/`
- Shell config: `~/.zshrc` (ONLY)

System-wide installations (GPU stack):
- NVIDIA driver: System-wide via apt/dnf
- CUDA: `/usr/local/cuda-*`
- Docker: System-wide daemon

## Testing Changes

### Test on Target OS
The playbook is designed to run locally. Test in this order:
1. Syntax check: `ansible-playbook main.yml --syntax-check`
2. Dry run: `ansible-playbook main.yml -i "localhost," -c local -K --check`
3. Minimal mode first: `./scripts/run-local.sh --minimal`
4. Full installation: `./scripts/run-local.sh`

### Test Multi-OS Support
For roles with OS-specific logic, test on:
- Ubuntu 24.04 (primary)
- Debian 12
- Fedora 41
- Raspbian (if modifying roles that should skip on Pi)
- WSL2 (if modifying GPU roles)

### Verify Idempotency
Run the playbook twice and ensure second run shows "ok" not "changed" for most tasks.

## Documentation Requirements

When modifying the playbook, update:
1. **README.md** - User-facing changes (new tools, OS support, usage)
2. **ARCHITECTURE.md** - Architecture changes (new roles, patterns, dependencies)
3. **This file (CLAUDE.md)** - Development workflow changes
4. **Role comments** - Keep role headers accurate with parameter descriptions

## Common Pitfalls

1. **Don't add .bashrc configs** - Only `.zshrc` is used
2. **Don't hardcode package names** - Always provide both apt and dnf variants
3. **Don't skip OS conditionals** - Even if testing on Ubuntu, add Fedora support
4. **Don't break Zsh-first order** - Other tools depend on `.zshrc` existing
5. **Don't forget user variables** - All roles need a `*_user` parameter
6. **Don't skip the init role** - It sets `target_user` which everything else needs
7. **Don't assume GPU present** - WSL2 and Raspbian automatically skip GPU roles

## Variable Reference

### Global Variables (set by user)
- `with_zsh`, `with_pyenv`, `with_homebrew`, `with_nvm`, `with_coding_tools` - Enable/disable dev tools (default: true)
- `with_driver`, `with_docker`, `with_cuda`, `with_ollama` - Enable/disable GPU stack (default: true)
- `final_reboot` - Reboot after installation (default: false)
- `skip_os_validation` - Skip OS version checks (default: true)

### Internal Variables (set by init role)
- `target_user` - User to configure (set to `ansible_user_id`)
- `is_wsl` - WSL2 detected (boolean)

### Role Variables
- Each role expects `<role>_user` (e.g., `pyenv_user`, `cuda_user`)
- Optional: `nvidia_driver_name`, `force_open_driver`, `cuda_version`

## Contact and Resources

- Full user documentation: `README.md`
- Architecture details: `ARCHITECTURE.md`
- OS compatibility matrix: `group_vars/all/os_compatibility.yml`
- Main playbook logic: `main.yml` (well-commented)
