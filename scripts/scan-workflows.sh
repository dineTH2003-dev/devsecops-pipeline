#!/usr/bin/env bash
# Checks GitHub Actions files for unsafe patterns.
# Usage: scan-workflows.sh [repository root]
source "$(dirname "$0")/lib.sh"
target=$(existing "${1:-$ROOT}")
[ -d "$target/.github/workflows" ] || die "no .github/workflows in $target"

if [ -n "${SARIF_DIR:-}" ]; then
  scanner --network=none --volume "$target:/src:ro" --workdir /src "$ZIZMOR" \
    --offline --no-progress --persona=pedantic --no-exit-codes --format=sarif . >"$SARIF_DIR/zizmor.sarif"
fi

log=$(mktemp)
trap 'rm -f "$log"' EXIT
# Offline: the online audits need a token, and scanner jobs must not hold one.
scanner --network=none --volume "$target:/src:ro" --workdir /src "$ZIZMOR" \
  --offline --no-progress --persona=pedantic --strict-collection . 2>&1 | tee "$log"

# zizmor skips files it does not recognise, so check that it read every workflow.
for file in "$target"/.github/workflows/*; do
  grep -qF "completed ./.github/workflows/$(basename "$file")" "$log" ||
    die "zizmor did not audit $(basename "$file")"
done
