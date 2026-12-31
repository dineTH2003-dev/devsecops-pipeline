#!/usr/bin/env bash
# Runs Semgrep with two public rule packs and our own rules.
# Usage: scan-code.sh [folder]
source "$(dirname "$0")/lib.sh"
target=$(existing "${1:-$ROOT}")

report=()
[ -z "${SARIF_DIR:-}" ] || report=(--sarif-output=/sarif/semgrep.sarif)

# --strict makes rule and configuration errors fail the scan.
scanner --volume "$target:/src:ro" --volume "$ROOT/.semgrep:/rules:ro" --workdir /src "${sarif[@]}" \
  "$SEMGREP" semgrep scan --error --strict --metrics=off --disable-version-check \
  --config p/security-audit --config p/owasp-top-ten --config /rules "${report[@]}" .
