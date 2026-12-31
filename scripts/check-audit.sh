#!/usr/bin/env bash
# Waits for a fresh Gatekeeper audit and fails if it lists any violation.
source "$(dirname "$0")/cluster-lib.sh"
started=$(date -u +%Y-%m-%dT%H:%M:%SZ)
fresh() {
  k get constraints -o json | jq -e --arg t "$started" \
    '(.items | length > 0) and all(.items[]; (.status.auditTimestamp // "") > $t)'
}
until_ok 120 "a new audit" fresh
k get constraints -o json | jq -r '
  .items[] | .metadata.name as $policy | .status.violations[]? |
  "\($policy)\t\(.kind) \(.namespace)/\(.name)\t\(.message)"' | tee "$ROOT/.local/audit.txt"
total=$(k get constraints -o json | jq '[.items[].status.totalViolations // 0] | add')
[ "$total" -eq 0 ] || { echo "audit: $total violation(s)" >&2; exit 1; }
echo "audit: no violations"
