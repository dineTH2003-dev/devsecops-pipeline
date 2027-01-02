#!/usr/bin/env bash
# Installs the policies. Usage: apply-policies.sh dryrun|deny
# Refuses to switch to deny while the audit still finds violations.
source "$(dirname "$0")/cluster-lib.sh"
case ${1:-} in
  dryrun) constraints=$MANIFESTS/policies/rollout ;;
  deny) constraints=$MANIFESTS/policies/constraints ;;
  *) die "usage: apply-policies.sh dryrun|deny" ;;
esac

[ "$1" = dryrun ] || "$ROOT/scripts/check-audit.sh"

# A constraint is rejected until its template has created the matching type.
for file in "$ROOT"/policies/templates/*.yaml; do k apply -f "$file"; done
k apply -f "$MANIFESTS/policies/expansion.yaml"
for name in $(k get constrainttemplates -o name); do
  until_ok 60 "$name to be ready" k wait --for=jsonpath='{.status.created}'=true --timeout=1s "$name"
  until_ok 60 "$name type" k wait --for=condition=established --timeout=1s "crd/${name##*/}.constraints.gatekeeper.sh"
done
until_ok 30 "constraints to apply" k apply -k "$constraints"

# Applying a constraint returns before Gatekeeper has loaded it.
enforced() {
  k get constraints -o json | jq -e '(.items | length > 0) and all(.items[];
    .metadata.generation as $g | (.status.byPod // []) |
    length > 0 and all(.[]; .enforced and .observedGeneration == $g))'
}
until_ok 60 "Gatekeeper to load the policies" enforced
k get constraints
