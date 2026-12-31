#!/usr/bin/env bash
# Scans the published image that k8s/deployment.yaml deploys.
source "$(dirname "$0")/lib.sh"
image=$(sed -nE 's/^ +image: *//p' "$ROOT/k8s/deployment.yaml")
[[ $image =~ @sha256:[0-9a-f]{64}$ ]] || die "k8s/deployment.yaml must name an image by digest: $image"
echo "scanning $image"
"$ROOT/scripts/scan-image.sh" "$image"
