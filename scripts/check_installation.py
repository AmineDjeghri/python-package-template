"""Check the exact installed distribution from an isolated directory."""

from importlib.metadata import distribution
import sys


def main():
    """Load only the selected distribution's entry points and verify its version."""
    name, version = sys.argv[1:]
    installed = distribution(name)
    if installed.version != version:
        raise ValueError(f"Expected {name} {version}; found {installed.version}")
    for entry_point in installed.entry_points:
        if entry_point.group == "console_scripts":
            entry_point.load()
    print(f"Installed {name} {installed.version}: entry points load")


if __name__ == "__main__":
    main()
