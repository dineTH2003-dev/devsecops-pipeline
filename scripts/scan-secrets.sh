#!/usr/bin/env bash
# Scans the full Git history for credentials. Usage: scan-secrets.sh [repository]
source "$(dirname "$0")/lib.sh"
target=$(existing "${1:-$ROOT}")
[ -e "$target/.git" ] || die "not a Git repository: $target"
[ "$(git -C "$target" rev-parse --is-shallow-repository)" = false ] || die "shallow clone: full history is required"

# Only the gate test overrides this, because its fake key can never be verified.
results=${SECRET_RESULTS:-verified,unknown}
scanner --volume "$target:/repo:ro" "$TRUFFLEHOG" \
  git file:///repo --results="$results" --fail --fail-on-scan-errors --no-update
