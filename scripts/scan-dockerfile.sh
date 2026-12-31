#!/usr/bin/env bash
# Lints a Dockerfile. Usage: scan-dockerfile.sh [Dockerfile]
source "$(dirname "$0")/lib.sh"
target=$(existing "${1:-$ROOT/app/Dockerfile}")
scanner --network=none --volume "$target:/Dockerfile:ro" "$HADOLINT" hadolint --no-color /Dockerfile
