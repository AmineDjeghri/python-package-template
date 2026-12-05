set shell := ["bash", "-cu"]
set windows-shell := ["powershell.exe", "-NoLogo", "-Command"]
set dotenv-load

# Colors (just built-in constants; they work on every shell, including PowerShell)
NC := NORMAL

# Extra flags for `uv sync` (CI and the Dockerfile set UV_SYNC_FLAGS=--locked ...)
UV_SYNC_FLAGS := env('UV_SYNC_FLAGS', '')

# Projects built and released as packages (space separated)
PACKAGE_PROJECTS := "."

# Container name of the development image
CONTAINER_NAME := "python-package-template"

# ============================================================================
# Help
# ============================================================================

# List the available recipes (default recipe)
[group('help')]
default:
    @just --list

alias help := default

# Show the available recipes, then report completion
[group('help')]
all: default
    @echo "{{ GREEN }}all complete{{ NC }}"

# ============================================================================
# Setup
# ============================================================================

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

# ============================================================================
# Check format
# ============================================================================

# Install the git hooks (checks on commit, commit message format)
[group('quality')]
pre-commit-install:
    @echo "{{ CYAN }}=========> Installing pre-commit...{{ NC }}"
    uv run prek install --hook-type pre-commit --hook-type commit-msg
    @echo "{{ GREEN }}pre-commit-install complete{{ NC }}"

# Used by install-dev: install the git hooks in a real checkout only (not in CI or Docker)
[private]
_pre-commit-install-auto:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -z "${CI:-}" ] && git rev-parse --git-dir >/dev/null 2>&1; then
        just pre-commit-install || echo "{{ YELLOW }}Git hooks not installed (see the error above); fix it, then run: just pre-commit-install{{ NC }}"
    fi

# Warn when the Git hooks are not installed (non-fatal; skipped in CI)
[group('quality')]
pre-commit-status:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -z "${CI:-}" ] && git rev-parse --git-dir >/dev/null 2>&1; then
        hooks=$(git rev-parse --git-path hooks)
        if [ -f "$hooks/pre-commit" ] && [ -f "$hooks/commit-msg" ]; then
            echo "{{ GREEN }}Git hooks installed.{{ NC }}"
        else
            echo "{{ YELLOW }}WARNING: Git hooks are not installed, so commits and commit messages go unchecked. Run: just pre-commit-install{{ NC }}"
        fi
    fi

# Run pre-commit checks, optionally with extra options such as --files a b (install hooks separately, once)
[group('quality')]
[positional-arguments]
pre-commit *args='--all-files':
    @echo "{{ CYAN }}=========> Running pre-commit...{{ NC }}"
    uv run prek run "$@"
    @echo "{{ GREEN }}pre-commit complete{{ NC }}"

# Lint code with Ruff
[group('quality')]
lint:
    @echo "{{ CYAN }}Linting code...{{ NC }}"
    uv run ruff check .
    @echo "{{ GREEN }}lint complete{{ NC }}"

# Format code with Ruff
[group('quality')]
format:
    @echo "{{ CYAN }}Formatting code...{{ NC }}"
    uv run ruff format .
    @echo "{{ GREEN }}format complete{{ NC }}"

# ============================================================================
# Run
# ============================================================================

# Run the Application
[group('run')]
run:
    @echo "{{ CYAN }}Starting Application...{{ NC }}"
    uv run python src/python_package_template/example.py
    @echo "{{ GREEN }}run complete{{ NC }}"

# ============================================================================
# Tests
# ============================================================================

# Run static checks, comprehensive software validation and strict docs
[group('test')]
check:
    @just pre-commit-status
    @just pre-commit
    @just test-all
    @just docs-build

# Run all self-contained software tests
[group('test')]
test-local workers='4' *args: (test-unit workers args)

# Run the unit tests and the built-wheel smoke (no integration tests exist yet)
[group('test')]
[positional-arguments]
test-all *args:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ "$#" -gt 0 ]; then
        echo "test-all requires the full suite; use a focused recipe (test-unit) for filters" >&2
        exit 1
    fi
    just test-local
    just test-installation

# Run package unit tests with pytest (N=4 workers; empty selection fails)
[group('test')]
[positional-arguments]
test-unit workers='4' *args:
    #!/usr/bin/env bash
    workers="$1"; shift
    # `just test-unit -k foo`: the first word is a pytest option, not a worker count
    if ! [[ "$workers" =~ ^([0-9]+|auto|logical)$ ]]; then set -- "$workers" "$@"; workers=4; fi
    uv run pytest tests/unit --numprocesses="$workers" "$@"

# Install the built wheel in a throwaway env and check the hello command loads
[group('test')]
test-installation: build-package
    #!/usr/bin/env bash
    set -euo pipefail
    wheel=$(ls -t dist/*.whl | head -1)
    uv run --isolated --no-project --with "$wheel" python -c \
        "from importlib.metadata import entry_points; ep = entry_points(group='console_scripts')['hello']; ep.load(); print('OK', ep.name, '->', ep.value)"

# ============================================================================
# Clean
# ============================================================================

# Removes all unused cache entries
[group('clean')]
prune-uv:
    @echo "{{ CYAN }}=========> Prune uv cache...{{ NC }}"
    uv cache prune
    @echo "{{ GREEN }}prune-uv complete{{ NC }}"

# Removes all cache entries from the cache directory
[group('clean')]
clean-uv-cache:
    @echo "{{ CYAN }}=========> Cleaning uv cache...{{ NC }}"
    uv cache clean
    @echo "{{ GREEN }}clean-uv-cache complete{{ NC }}"

# Clean up cache and temp files
[group('clean')]
clean: clean-uv-cache
    #!/usr/bin/env bash
    set -euo pipefail
    echo "{{ CYAN }}Cleaning up...{{ NC }}"
    rm -rf .pytest_cache .ruff_cache __pycache__
    find . -type d -name "__pycache__" -exec rm -rf {} +
    echo "{{ GREEN }}clean complete{{ NC }}"

# ============================================================================
# CI (local GitHub Actions)
# ============================================================================

# Install GitHub Actions act for local testing
[group('ci')]
install-act:
    @echo "{{ CYAN }}=========> Installing github actions act to test locally{{ NC }}"
    curl --proto '=https' --tlsv1.2 -sSf https://raw.githubusercontent.com/nektos/act/master/install.sh | bash
    @echo "{{ YELLOW }}Github act version is :{{ NC }}"
    ./bin/act --version
    @echo "{{ GREEN }}install-act complete{{ NC }}"

# Run Github Actions locally
[group('ci')]
act: install-act
    @echo "{{ CYAN }}Running Github Actions locally...{{ NC }}"
    ./bin/act --env-file .env
    @echo "{{ GREEN }}act complete{{ NC }}"

# Clear GitHub local caches
[group('ci')]
clear_ci_cache:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "{{ CYAN }}Clearing CI cache...{{ NC }}"
    echo "{{ YELLOW }}Clearing Github ACT local cache...{{ NC }}"
    rm -rf ~/.cache/act ~/.cache/actcache
    echo "{{ GREEN }}clear_ci_cache complete{{ NC }}"

# ============================================================================
# Build and docs
# ============================================================================

# Build and verify a wheel and sdist for every package
[group('build')]
build-package:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "{{ CYAN }}Building Python packages...{{ NC }}"
    rm -rf dist
    for project in {{ PACKAGE_PROJECTS }}; do uv build --out-dir dist "$project"; done
    uv run --no-sync python scripts/release_artifacts.py files {{ PACKAGE_PROJECTS }}
    echo "{{ GREEN }}build-package complete{{ NC }}"

# Serve documentation locally (requires install-dev or install-tools)
[group('docs')]
deploy-doc-local:
    @echo "{{ CYAN }}Deploying documentation locally...{{ NC }}"
    uv run --no-sync properdocs serve
    @echo "{{ GREEN }}deploy-doc-local complete{{ NC }}"

# Build and deploy documentation to GitHub Pages
[group('docs')]
deploy-doc-gh:
    @echo "{{ CYAN }}Deploying documentation in github actions..{{ NC }}"
    uv run --no-sync properdocs gh-deploy --strict
    @echo "{{ GREEN }}deploy-doc-gh complete{{ NC }}"

# Build strict documentation without starting a server
[group('docs')]
docs-build:
    #!/usr/bin/env bash
    set -euo pipefail
    uv run --no-sync properdocs build -f properdocs.yml --strict --site-dir "$(mktemp -d)"

# ============================================================================
# Docker
# ============================================================================

# Build the development image
[group('docker')]
docker-build:
    @echo "{{ CYAN }}Building docker image...{{ NC }}"
    docker build -t {{ CONTAINER_NAME }} --progress=plain .
    @echo "{{ GREEN }}docker-build complete{{ NC }}"

# Open a shell in the built image (project copied at build time)
[group('docker')]
docker-prod: docker-build
    @echo "{{ CYAN }}Opening a shell in the image...{{ NC }}"
    docker run -it --rm --name {{ CONTAINER_NAME }}-prod {{ CONTAINER_NAME }}

# Open a shell with this project mounted in /app
[group('docker')]
docker-dev: docker-build
    @echo "{{ CYAN }}Opening a shell with the project mounted...{{ NC }}"
    docker run -it --rm -v "{{ justfile_directory() }}":/app --name {{ CONTAINER_NAME }}-dev {{ CONTAINER_NAME }}

# ============================================================================
# Release
# Local releases and .github/workflows/release.yml use the same guarded recipes.
# semantic-release builds and validates packages before publishing a version.
# ============================================================================

# Report whether a release can run: branch, tree, origin sync, tag, GitHub release
[group('release')]
release-status:
    uv run --no-sync python scripts/release_status.py

# Build, version, CHANGELOG, commit, tag, push and GitHub release (main/dev, clean, in sync)
[group('release')]
release-version:
    #!/usr/bin/env bash
    set -euo pipefail
    branch=$(git rev-parse --abbrev-ref HEAD)
    case "$branch" in main|dev) ;; *) echo "Release from main or dev only (on $branch)" >&2; exit 1 ;; esac
    if [ -n "$(git status --porcelain)" ]; then
        printf 'Uncommitted changes: commit or stash them first (a release commit would carry them):\n%s\n' "$(git status --porcelain)" >&2
        exit 1
    fi
    git fetch -q origin "$branch"
    head=$(git rev-parse HEAD)
    if [ "$head" != "$(git rev-parse "origin/$branch")" ]; then
        echo "$branch is not in sync with origin/$branch (ahead/behind: $(git rev-list --left-right --count "$branch...origin/$branch")): pull or push first" >&2
        exit 1
    fi
    tag=$(uv run --no-sync python scripts/release_artifacts.py tag)
    tagged=false
    [ "$head" != "$(git rev-parse -q --verify "refs/tags/$tag^{commit}" 2>/dev/null)" ] || tagged=true
    if [ "${GITHUB_ACTIONS:-}" = true ] && [ "$head" != "${GITHUB_SHA:-}" ]; then
        if [ "$tagged" != true ] || [ "$(git rev-parse HEAD^ 2>/dev/null)" != "${GITHUB_SHA:-}" ] ||
           [ "$(git log -1 --format=%s)" != "chore(release): $tag [skip ci]" ] ||
           git rev-parse -q --verify HEAD^2 >/dev/null 2>&1; then
            echo "Branch advanced beyond the tested commit; release from its own validated workflow" >&2
            exit 1
        fi
        changes=$(git diff --name-only "${GITHUB_SHA:-}" HEAD)
        for path in $changes; do
            case "$path" in CHANGELOG.md|uv.lock|pyproject.toml|backend/pyproject.toml|frontend/pyproject.toml) ;;
            *) echo "Release retry contains unvalidated application changes" >&2; exit 1 ;; esac
        done
    fi
    if [ -z "${GH_TOKEN:-}" ]; then GH_TOKEN=$(gh auth token 2>/dev/null) || GH_TOKEN=""; fi
    if [ -z "$GH_TOKEN" ]; then
        if [ -t 0 ]; then
            echo "Not logged in: run 'gh auth login', or paste a token now."
            printf "GitHub token (repo scope, input hidden): "; stty -echo; read -r GH_TOKEN; stty echo; echo
        else
            echo "No GitHub token: set GH_TOKEN or run gh auth login" >&2
            exit 1
        fi
    fi
    export GH_TOKEN
    output() { [ -z "${GITHUB_OUTPUT:-}" ] || printf 'released=%s\ntagged=%s\nversion=%s\ntag=%s\n' "$1" "$2" "${3#v}" "$3" >> "$GITHUB_OUTPUT"; }
    if [ "$tagged" = true ]; then echo "$tag already exists at HEAD; artifact upload can be retried"; output false true "$tag"; exit 0; fi
    [ -n "${GIT_COMMIT_AUTHOR:-}" ] || GIT_COMMIT_AUTHOR="$(git config user.name) <$(git config user.email)>"
    export GIT_COMMIT_AUTHOR
    version=$(PYTHONPATH=. uv run --group dev semantic-release version --print)
    if [ -z "$version" ] || git rev-parse -q --verify "refs/tags/v$version" >/dev/null; then
        echo "No releasable commit since the last tag"; output false false "$tag"; exit 0
    fi
    PYTHONPATH=. GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.hooksPath GIT_CONFIG_VALUE_0=/dev/null \
        uv run --group dev semantic-release -v version
    echo "Released v$version"; output true true "v$version"

# Attach every package's wheel and sdist to the current GitHub release
[group('release')]
release-assets:
    #!/usr/bin/env bash
    set -euo pipefail
    tag=$(uv run --no-sync python scripts/release_artifacts.py tag)
    files=$(uv run --no-sync python scripts/release_artifacts.py files {{ PACKAGE_PROJECTS }})
    if [ "$(git rev-parse -q --verify "refs/tags/$tag^{commit}")" != "$(git rev-parse HEAD)" ]; then
        echo "$tag must point at HEAD before uploading its artifacts" >&2
        exit 1
    fi
    if ! gh release view "$tag" >/dev/null 2>&1; then
        case "$tag" in *-*) pre="--prerelease" ;; *) pre="" ;; esac
        gh release create "$tag" --verify-tag --title "$tag" --generate-notes $pre
    fi
    gh release upload "$tag" $files --clobber

# Build and publish a new release, or finish uploading the release at HEAD
[group('release')]
release:
    #!/usr/bin/env bash
    set -euo pipefail
    just release-version
    tag=$(uv run --no-sync python scripts/release_artifacts.py tag)
    if [ "$(git rev-parse -q --verify "refs/tags/$tag^{commit}" 2>/dev/null)" != "$(git rev-parse HEAD)" ]; then
        echo "Nothing released: stopping"; exit 0
    fi
    uv run --no-sync python scripts/release_artifacts.py files {{ PACKAGE_PROJECTS }} >/dev/null 2>&1 || just build-package
    just release-assets
