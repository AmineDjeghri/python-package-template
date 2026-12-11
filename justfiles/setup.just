# Setup: install uv and the project dependencies.

# Install uv
[group('setup')]
[unix]
install-uv:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "{{ CYAN }}=========> installing uv {{ NC }}"
    if command -v uv >/dev/null 2>&1; then
        echo "{{ GREEN }}uv exists at $(command -v uv) {{ NC }}"
        uv --version
    else
        echo "{{ YELLOW }}Installing uv{{ NC }}"
        curl -LsSf https://astral.sh/uv/install.sh | env UV_INSTALL_DIR="$HOME/.local/bin" sh
    fi
    echo "{{ GREEN }}install-uv complete{{ NC }}"

# Install uv
[group('setup')]
[windows]
install-uv:
    $ErrorActionPreference = 'Stop'; $uv = Get-Command uv -ErrorAction SilentlyContinue; if ($uv) { Write-Host 'uv exists at' $uv.Source -ForegroundColor Green; uv --version } else { Write-Host 'Installing uv' -ForegroundColor Yellow; irm https://astral.sh/uv/install.ps1 | iex }

# Explicitly update an existing uv installation
[group('setup')]
update-uv:
    uv self update

# Install quality and docs tools without application dependencies
[group('setup')]
install-tools:
    uv sync --only-group dev --only-group docs {{ UV_SYNC_FLAGS }}

# Install release tools without application dependencies
[group('setup')]
install-release:
    uv sync --only-group dev {{ UV_SYNC_FLAGS }}

# Install all dev dependencies
[group('setup')]
install-dev:
    @echo "{{ CYAN }}=========> install-dev...{{ NC }}"
    @echo "{{ YELLOW }}=========> Installing dependencies... Development dependencies (dev & docs) will be installed by install-dev.{{ NC }}"
    uv sync --all-groups {{ UV_SYNC_FLAGS }}
    @echo "{{ GREEN }}Dependencies installed.{{ NC }}"
    @just _pre-commit-install-auto
    @echo "{{ GREEN }}install-dev complete{{ NC }}"

# Install prod dependencies only
[group('setup')]
install-prod:
    @echo "{{ CYAN }}=========> Installing dependencies (PROD)...{{ NC }}"
    uv sync {{ UV_SYNC_FLAGS }}
    @echo "{{ GREEN }}Dependencies installed.{{ NC }}"
    @echo "{{ GREEN }}install-prod complete{{ NC }}"
