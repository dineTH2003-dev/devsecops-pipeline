#!/usr/bin/env bash
# Scans an image. Reports everything, then fails on high and critical
# vulnerabilities that have a fix, on secrets and on an unsupported base system.
# Usage: scan-image.sh [image.tar | registry/image@sha256:...]
source "$(dirname "$0")/lib.sh"
target=${1:-$ROOT/.local/image.tar}
if [[ $target =~ @sha256:[0-9a-f]{64}$ ]]; then
  source_options=() # Trivy reads a published image straight from its registry.
  source_arguments=("$target")
else
  target=$(existing "$target")
  source_options=(--volume "$target:/image.tar:ro")
  source_arguments=(--input /image.tar)
fi
mkdir -p "$ROOT/.local/trivy"

# Fails if an accepted risk is incomplete or has expired.
# A file per run, because scans may run at the same time.
mkdir -p "$ROOT/.local/tmp"
ignore=$(mktemp "$ROOT/.local/tmp/trivyignore.XXXXXX")
trap 'rm -f "$ignore"' EXIT
"$ROOT/scripts/check-exceptions.sh" "${EXCEPTIONS:-$ROOT/exceptions/accepted-risks.json}" "$ignore"

trivy_image() {
  scanner "${source_options[@]}" "${sarif[@]}" --volume "$ROOT/.local/trivy:/cache" --volume "$ignore:/ignore.yaml:ro" "$TRIVY" \
    image --cache-dir /cache --quiet --no-progress "$@" "${source_arguments[@]}"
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
trivy_image --scanners vuln,secret --severity HIGH,CRITICAL --ignore-unfixed --ignorefile /ignore.yaml \
  --skip-db-update --exit-code 1 --exit-on-eol 1
