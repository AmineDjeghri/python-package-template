# Tests: the check gate and the test suites.

# Run static checks, comprehensive software validation and strict docs
[group('test')]
[unix]
[positional-arguments]
check *args:
    @uv run --no-sync python -m scripts.tasks check "$@"

[group('test')]
[windows]
[script('powershell.exe', '-NoLogo', '-NoProfile', '-File')]
[extension('.ps1')]
[positional-arguments]
check *args:
    $ErrorActionPreference = 'Stop'
    & uv run --no-sync python -m scripts.tasks check @args
    exit $LASTEXITCODE

# Run all self-contained software tests
[group('test')]
[unix]
[positional-arguments]
test-local *args:
    @uv run --no-sync python -m scripts.tasks test-local "$@"

[group('test')]
[windows]
[script('powershell.exe', '-NoLogo', '-NoProfile', '-File')]
[extension('.ps1')]
[positional-arguments]
test-local *args:
    $ErrorActionPreference = 'Stop'
    & uv run --no-sync python -m scripts.tasks test-local @args
    exit $LASTEXITCODE

# Run the unit tests and the built-wheel smoke (no integration tests exist yet)
[group('test')]
[unix]
[positional-arguments]
test-all *args:
    @uv run --no-sync python -m scripts.tasks test-all "$@"

[group('test')]
[windows]
[script('powershell.exe', '-NoLogo', '-NoProfile', '-File')]
[extension('.ps1')]
[positional-arguments]
test-all *args:
    $ErrorActionPreference = 'Stop'
    & uv run --no-sync python -m scripts.tasks test-all @args
    exit $LASTEXITCODE

# Run package unit tests with pytest (N=4 workers; empty selection fails)
[group('test')]
[unix]
[positional-arguments]
test-unit *args:
    @uv run --no-sync python -m scripts.tasks test-unit "$@"

[group('test')]
[windows]
[script('powershell.exe', '-NoLogo', '-NoProfile', '-File')]
[extension('.ps1')]
[positional-arguments]
test-unit *args:
    $ErrorActionPreference = 'Stop'
    & uv run --no-sync python -m scripts.tasks test-unit @args
    exit $LASTEXITCODE

# Install the built wheel in a throwaway env and check the hello command loads
[group('test')]
[unix]
[positional-arguments]
test-installation *args:
    @uv run --no-sync python -m scripts.tasks test-installation "$@"

[group('test')]
[windows]
[script('powershell.exe', '-NoLogo', '-NoProfile', '-File')]
[extension('.ps1')]
[positional-arguments]
test-installation *args:
    $ErrorActionPreference = 'Stop'
    & uv run --no-sync python -m scripts.tasks test-installation @args
    exit $LASTEXITCODE
