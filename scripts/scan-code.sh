#!/usr/bin/env bash
# Runs Semgrep with two public rule packs and our own rules.
# Usage: scan-code.sh [folder]
source "$(dirname "$0")/lib.sh"
target=$(existing "${1:-$ROOT}")

# Download the packs here so that Semgrep itself can run without a network.
# They are kept for a day. A failed download fails the scan.
packs=$ROOT/.local/semgrep
mkdir -p "$packs"
for pack in security-audit owasp-top-ten; do
  file=$packs/$pack.yml
  if [ -z "$(find "$file" -mmin -1440 2>/dev/null)" ]; then
    part=$(mktemp "$packs/$pack.XXXXXX")
    curl --fail --silent --show-error --location --retry 3 --max-time 120 \
      --output "$part" "https://semgrep.dev/c/p/$pack" || { rm -f "$part"; die "could not download rule pack $pack"; }
    grep -q '^ *- id:\|"id":' "$part" || { rm -f "$part"; die "rule pack $pack holds no rules"; }
    mv "$part" "$file"
  fi
done

report=()
[ -z "${SARIF_DIR:-}" ] || report=(--sarif-output=/sarif/semgrep.sarif)

# --strict makes rule and configuration errors fail the scan.
scanner --network=none --volume "$target:/src:ro" --volume "$ROOT/.semgrep:/rules:ro" \
  --volume "$packs:/packs:ro" --workdir /src "${sarif[@]}" \
  "$SEMGREP" semgrep scan --error --strict --metrics=off --disable-version-check \
  --config /packs/security-audit.yml --config /packs/owasp-top-ten.yml --config /rules "${report[@]}" .
