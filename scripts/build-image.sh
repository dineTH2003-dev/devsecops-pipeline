#!/usr/bin/env bash
# Builds the service image and saves it as a file.
# The scanner reads the file, so it never needs access to the Docker socket.
# Usage: build-image.sh [Dockerfile] [name] [output]
source "$(dirname "$0")/lib.sh"
dockerfile=$(existing "${1:-$ROOT/app/Dockerfile}")
name=${2:-shipping-quote:local}
output=${3:-$ROOT/.local/image.tar}
mkdir -p "$(dirname "$output")"
docker build --quiet --platform linux/amd64 --tag "$name" --file "$dockerfile" "$ROOT/app"
docker save --output "$output" "$name"
