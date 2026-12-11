# Docker: the development image.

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
