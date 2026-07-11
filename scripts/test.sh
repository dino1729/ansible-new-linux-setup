#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT_DIR"

ansible-playbook main.yml --syntax-check -i "localhost," -c local
ansible-playbook tests/test_platform_matrix.yml -i "localhost,"
ansible-playbook tests/test_gpu_validation.yml -i "localhost,"
ansible-lint
yamllint .
shellcheck scripts/run-local.sh scripts/minimal-install.sh scripts/test.sh

if rg -n 'curl[^|]*\|[[:space:]]*(sh|bash)' roles scripts; then
  echo "Unverified curl-to-shell pipeline detected" >&2
  exit 1
fi

if rg -n 'groups:[[:space:]]*docker,sudo' roles; then
  echo "Docker role must not grant sudo membership" >&2
  exit 1
fi
