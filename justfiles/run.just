# Run: start the application.

# Run the Application
[group('run')]
run:
    @echo "{{ CYAN }}Starting Application...{{ NC }}"
    uv run --no-sync python src/python_package_template/example.py
    @echo "{{ GREEN }}run complete{{ NC }}"
