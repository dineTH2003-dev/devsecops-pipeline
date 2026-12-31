#!/usr/bin/env bash
# gator exits 0 for a policy that only warns, so a policy set to anything but
# "deny" would silently stop protecting us. Usage: check-policies.sh [folder]
source "$(dirname "$0")/lib.sh"
target=$(existing "${1:-$ROOT/policies/constraints}")
count=0
for file in "$target"/*.yaml; do
  [ "$(basename "$file")" = kustomization.yaml ] && continue
  [ "$(grep -c '^kind:' "$file")" -eq 1 ] || die "one constraint per file, please: $file"
  if [ "$(grep -E '^ *enforcementAction:' "$file" | tr -d ' ')" != "enforcementAction:deny" ]; then
    echo "not set to deny: $file"; exit 1
  fi
  grep -qF -- "- $(basename "$file")" "$target/kustomization.yaml" || { echo "missing from kustomization.yaml: $file"; exit 1; }
  count=$((count + 1))
done
[ "$count" -gt 0 ] || die "no policies in $target"
echo "$count policies, all set to deny"
