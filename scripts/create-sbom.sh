#!/usr/bin/env bash
# Lists everything in the saved image in SPDX format.
# Usage: create-sbom.sh [image.tar] [output]
source "$(dirname "$0")/lib.sh"
target=$(existing "${1:-$ROOT/.local/image.tar}")
output=${2:-$ROOT/.local/sbom.spdx.json}
scanner --network=none --volume "$target:/image.tar:ro" "$TRIVY" \
  image --input /image.tar --cache-dir /tmp/cache --quiet --format spdx-json >"$output"
packages=$(jq '.packages | length' "$output")
[ "$packages" -gt 5 ] || die "the SBOM lists only $packages packages"
echo "SBOM lists $packages packages: $output"
