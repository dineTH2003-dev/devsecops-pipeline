#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
scan=$SCRIPTS/scan-manifests.sh
bad=$GATES/manifests/bad
accepts "the service's manifests" "$scan"

# Each sample is our Deployment with one fault, so only one policy should object.
while read -r sample policy; do
  blocks "Deployment: $sample" 1 "\[\"?$policy\"?\]" "$scan" "$bad/$sample.yaml" policy
done <<'LIST'
runs-as-root no-root-containers
privileged no-privileged-containers
privilege-escalation no-privilege-escalation
wrong-registry only-our-registry
latest-tag no-latest-tag
no-limits resource-limits
LIST

blocks "Trivy finds the root user too" 1 "KSV-?0012" "$scan" "$bad/runs-as-root.yaml" config

sed 's/replicas: 2/replicaz: 2/' "$ROOT/k8s/deployment.yaml" >"$WORK/typo.yaml"
blocks "misspelled field" 1 "replicaz" "$scan" "$WORK/typo.yaml" schema

accepts "every policy set to deny" "$SCRIPTS/check-policies.sh"
cp -r "$ROOT/policies/constraints" "$WORK/weak"
sed -i 's/enforcementAction: deny/enforcementAction: dryrun/' "$WORK/weak/no-root.yaml"
blocks "policy weakened to dryrun" 1 "not set to deny" "$SCRIPTS/check-policies.sh" "$WORK/weak"
