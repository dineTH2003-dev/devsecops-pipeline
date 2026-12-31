#!/usr/bin/env bash
# Scans a saved image. Reports everything, then fails on high and critical
# vulnerabilities that have a fix, on secrets and on an unsupported base system.
# Usage: scan-image.sh [image.tar]
source "$(dirname "$0")/lib.sh"
target=$(existing "${1:-$ROOT/.local/image.tar}")
mkdir -p "$ROOT/.local/trivy"

trivy_image() {
  scanner --volume "$target:/image.tar:ro" "${sarif[@]}" --volume "$ROOT/.local/trivy:/cache" "$TRIVY" \
    image --input /image.tar --cache-dir /cache --quiet --no-progress "$@"
}
echo "== All known vulnerabilities (report only)"
trivy_image --scanners vuln --exit-code 0
if [ -n "${SARIF_DIR:-}" ]; then
  trivy_image --scanners vuln --exit-code 0 --skip-db-update --format sarif --output /sarif/image.tmp
  # Point findings at the file that decides what is in the image.
  jq '(.runs[].results[].locations[].physicalLocation.artifactLocation.uri) = "app/Dockerfile"' \
    "$SARIF_DIR/image.tmp" >"$SARIF_DIR/trivy-image.sarif"
  rm "$SARIF_DIR/image.tmp"
fi
echo "== Gate: high and critical with a fix, secrets, end-of-life system"
trivy_image --scanners vuln,secret --severity HIGH,CRITICAL --ignore-unfixed \
  --skip-db-update --exit-code 1 --exit-on-eol 1
