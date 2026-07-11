# Architecture

## Execution flow

`main.yml` is the orchestration entry point. It runs six plays:

1. Wait for remote connectivity when the connection is not local.
2. Perform non-mutating disk, network, and package-lock preflight checks.
3. Gather facts and resolve the platform profile in the `init` role.
4. Install enabled components in dependency order.
5. Optionally reboot when `final_reboot=true`.
6. Print a fact-backed completion summary.

The Main play orders roles as follows:

```text
Zsh -> pyenv -> Homebrew -> nvm -> coding tools
    -> NVIDIA driver -> Docker/NVIDIA runtime
    -> Ollama/Open WebUI -> CUDA -> GPU validation
```

Validation is intentionally last. Docker GPU and CUDA checks cannot report success before those components exist.
If a driver package changes, the driver role flushes its reboot handler before dependent roles. Remote targets reboot automatically; local targets receive an explicit reboot requirement and cannot pass GPU validation until the playbook is rerun after reboot.

## Platform policy

`group_vars/all/os_compatibility.yml` is the source of truth for supported distributions, versions, architectures, feature capabilities, versions, checksums, and image digests.

The `init` role derives:

- `platform_key`, WSL2/Raspberry Pi identity, and NVIDIA GPU presence.
- Platform capabilities for driver, CUDA, Docker, and Ollama.
- `effective_with_*` facts from explicit flags or safe auto-detection.
- `effective_with_nvidia_container_toolkit` only when Docker and a usable NVIDIA GPU path are both present.

An explicit incompatible request fails before the privileged Main play. WSL2 and Raspberry Pi are handled with role conditions; no role terminates the host's entire play.

## Package and trust model

- Ubuntu/Debian use verified APT signing material and DEB822 repositories.
- Fedora uses verified repository definitions and DNF/YUM repository modules.
- Raspberry Pi OS uses the matching Debian Docker repository and never enters NVIDIA roles.
- NVIDIA driver packages track the configured branch through native package-manager locking.
- CUDA uses toolkit-only packages, which avoids pulling a display driver into WSL2.
- Docker adds the target user only to the `docker` group.

No role performs a full OS upgrade, deletes Debconf state, removes `EXTERNALLY-MANAGED`, or force-overwrites packages. Transient repository operations retry; deterministic configuration/package failures stop with their original evidence.

External code follows a fail-closed policy:

- Python controller dependencies are exact, hash-locked, and installed in a private virtual environment.
- Galaxy collections use exact versions.
- Remote scripts use versioned URLs where available and mandatory SHA-256 checksums.
- Git installations use exact tags or commits.
- NPM packages include exact versions.
- Open WebUI uses an immutable OCI image digest and is reconciled idempotently without unconditional removal.

## State and validation

Roles set component status facts after successful installation. The GPU validation role treats every enabled check as authoritative:

- Native driver or WSL passthrough: `nvidia-smi` must succeed and enumerate a device.
- CUDA: the pinned `nvcc` path must succeed.
- NVIDIA container runtime: a pinned CUDA test container must execute `nvidia-smi` successfully.
- Docker, Ollama, and Open WebUI have daemon/port health checks in their owning roles.

Disabled features are skipped and labeled disabled. Failed enabled features stop execution, so the Summary play cannot print a false success for that host.

## Testing strategy

- `tests/test_platform_matrix.yml` exercises supported CPU, GPU, WSL2, Fedora, Debian, Ubuntu, and Raspberry Pi profiles without privileged mutations.
- `tests/test_gpu_validation.yml` injects pass/fail results and proves failed enabled checks stop the role.
- `tests/core_tools_smoke.yml` supports containerized second-run idempotence testing.
- `scripts/test.sh` combines syntax, Ansible lint, YAML lint, ShellCheck, and security-policy searches.
- `.github/workflows/ci.yml` runs the controller-version matrix and containerized core-role smoke jobs.

Hardware-dependent driver loading, CUDA compilation, and Docker GPU execution remain manual acceptance gates because hosted CI has no representative NVIDIA kernel/device path.
