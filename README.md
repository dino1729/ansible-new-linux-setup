# Linux Development Environment Setup

Ansible automation for a pinned Linux development environment with optional NVIDIA, CUDA, Docker, Ollama, and Open WebUI support.

## Supported platforms

| Platform | Versions | Architecture | GPU stack | Docker/Ollama |
|---|---|---|---|---|
| Ubuntu | 24.04, 26.04 | x86_64, arm64 | NVIDIA/CUDA on x86_64 | Yes |
| Debian | 12, 13 | x86_64, arm64 | NVIDIA/CUDA on x86_64 | Yes |
| Fedora | 44 | x86_64, arm64 | NVIDIA/CUDA on x86_64 | Yes |
| WSL2 Ubuntu | 24.04, 26.04 | x86_64 | Windows driver passthrough; Linux driver never installed | Yes |
| Raspberry Pi OS | Debian 12/13 based, 64-bit | arm64 | CPU only | Yes |

Ubuntu 22.04, Ubuntu 25.10, Debian 11, Fedora 39-41, and 32-bit Raspberry Pi OS are not first-class targets. Unsupported versions fail before privileged changes unless `skip_os_validation=true` is explicitly supplied; privileged feature gates still remain enforced.

## Quick start

Run as a regular user with sudo access:

```bash
git clone <repository-url>
cd ansible-new-linux-setup
./scripts/run-local.sh
```

The runner creates a hash-locked Ansible controller under `${XDG_DATA_HOME:-~/.local/share}/ansible-new-linux-setup`, installs exact Galaxy collections, and then runs the local playbook. It never removes the distribution's PEP 668 protection.

Common profiles:

```bash
./scripts/run-local.sh --minimal
./scripts/run-local.sh --no-driver
./scripts/run-local.sh --no-cuda
./scripts/run-local.sh --no-docker
./scripts/run-local.sh --no-ollama
./scripts/run-local.sh --minimal --with-docker
```

Direct invocation remains supported after installing `requirements.yml`:

```bash
ansible-galaxy collection install -r requirements.yml
ansible-playbook main.yml -i "localhost," -c local -K
```

## Feature behavior

- If `with_driver` is omitted, the driver is enabled only for a detected physical NVIDIA GPU on a supported native x86_64 host.
- If `with_cuda` is omitted, CUDA is enabled only for a detected NVIDIA GPU or WSL2 passthrough on a qualified x86_64 platform.
- Explicitly requesting an incompatible driver, CUDA, Docker, Ollama, or coding-tools combination fails during preflight.
- WSL2 never installs a Linux display driver. It installs only `cuda-toolkit-*` when CUDA is enabled.
- Raspberry Pi OS is CPU-only. NVIDIA driver, CUDA, and NVIDIA Container Toolkit tasks never run there.
- Validation runs after driver, Docker, NVIDIA runtime, and CUDA setup. An enabled component that fails validation fails the playbook.
- When a local driver install changes kernel modules, the play reports that a reboot is required and validation stays fail-closed until you reboot and rerun it. Remote runs reboot at that dependency boundary automatically.

Available public flags default to enabled except the auto-detected driver/CUDA flags:

| Variable | Behavior when omitted |
|---|---|
| `with_zsh` | Enabled |
| `with_pyenv` | Enabled |
| `with_homebrew` | Enabled |
| `with_nvm` | Enabled |
| `with_coding_tools` | Enabled |
| `with_driver` | Auto-detected |
| `with_docker` | Enabled when supported |
| `with_ollama` | Enabled when Docker is enabled |
| `with_cuda` | Auto-detected |
| `final_reboot` | Disabled |

## Pinned defaults

- Ansible Core 2.19.11 on Python 3.11; 2.21.1 on Python 3.12-3.14.
- `ansible.posix` 2.2.0 and `community.docker` 5.2.1.
- Docker Engine 29.6.1, NVIDIA branch R580, CUDA Toolkit 13.3.
- Ollama 0.30.10 and Open WebUI v0.10.1 by multi-architecture image digest.
- nvm 0.40.4, Node.js 24.18.0 LTS, and pyenv 2.6.27.
- Claude Code 2.1.207, Gemini CLI 0.50.0, and Codex CLI 0.144.1.

Downloaded installers, repository keys, and repository definitions are checksum-verified. Git-based tools use fixed tags or commits. Override a downloaded artifact only by supplying both its version/URL and matching checksum or digest.

To update controller dependencies, change the matching `.in` file and regenerate its lock:

```bash
uv pip compile --generate-hashes --python-version 3.11 requirements-controller-py311.in -o requirements-controller-py311.lock
uv pip compile --generate-hashes --python-version 3.12 requirements-controller-py312.in -o requirements-controller-py312.lock
```

## Memory-constrained installation

When Ansible itself is too heavy, use the standalone core-tools installer as a regular user:

```bash
./scripts/minimal-install.sh
```

Do not prefix it with `sudo`. The script requests sudo for individual package operations, verifies downloaded installers, preserves existing `.zshrc` content, and rejects root execution.

## Verification

Install the development checks, then run:

```bash
./scripts/test.sh
```

The suite performs syntax validation, feature-matrix and mocked GPU tests, Ansible lint, YAML lint, ShellCheck, and supply-chain policy checks. GitHub Actions also exercises the pinned controller on Python 3.11/3.12 and runs the Zsh core role twice in Ubuntu 24.04, Debian 12/13, and Fedora 44 containers.

Real GPU acceptance still requires compatible hardware:

```bash
nvidia-smi
nvcc --version
docker run --rm --gpus all nvidia/cuda:13.3.0-base-ubuntu24.04 nvidia-smi
docker info
curl --fail http://127.0.0.1:11434/api/tags
curl --fail http://127.0.0.1:3000/
```

The final playbook summary reports each component as installed, disabled, validated, or not requested. It is emitted only after all enabled validations pass.
