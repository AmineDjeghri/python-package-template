set shell := ["bash", "-cu"]
set windows-shell := ["powershell.exe", "-NoLogo", "-Command"]
set dotenv-load
set dotenv-path := ".env"

# Colors (just built-in constants; they work on every shell, including PowerShell)
NC := NORMAL

# Extra flags for `uv sync` (CI and the Dockerfile set UV_SYNC_FLAGS=--locked ...)
UV_SYNC_FLAGS := env('UV_SYNC_FLAGS', '')

# Projects built and released as packages (space separated)
export PACKAGE_PROJECTS := env('PACKAGE_PROJECTS', '.')

# Container name of the development image
CONTAINER_NAME := "python-package-template"

# Recipes live in justfiles/<group>.just, one file per [group]
import 'justfiles/help.just'
import 'justfiles/setup.just'
import 'justfiles/quality.just'
import 'justfiles/run.just'
import 'justfiles/test.just'
import 'justfiles/clean.just'
import 'justfiles/ci.just'
import 'justfiles/build.just'
import 'justfiles/docs.just'
import 'justfiles/docker.just'
import 'justfiles/release.just'
