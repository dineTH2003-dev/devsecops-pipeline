#!/usr/bin/env bash
# Proves that the running cluster refuses bad workloads and runs the good one.
# Needs a cluster with the policies set to deny and the service deployed.
source "$(dirname "$0")/../gates/lib.sh"
source "$ROOT/scripts/cluster-lib.sh"

accepts "the service is running" k -n demo rollout status deployment/shipping-quote --timeout=60s
accepts "the service answers" k get --raw /api/v1/namespaces/demo/services/shipping-quote:http/proxy/healthz

# demo-test has no signature check, which would refuse some samples before
# Gatekeeper sees them.
ns=demo-test
trap 'rm -rf "$WORK"; k delete namespace "$ns" --ignore-not-found --wait=false >/dev/null' EXIT
sed -e "s/name: demo$/name: $ns/" -e "/policy.sigstore.dev/d" "$MANIFESTS/k8s/namespace.yaml" | k apply -f - >/dev/null
in_test() { sed "s/namespace: demo$/namespace: $ns/" "$1" | k apply -f -; }

# Two policies refuse "privileged", because Kubernetes ties it to escalation.
while read -r sample policy; do
  blocks "Deployment: $sample" 1 "\[$policy\] \[Implied by expand-workloads\]" \
    in_test "$MANIFESTS/tests/gates/manifests/bad/$sample.yaml"
done <<'LIST'
runs-as-root no-root-containers
privileged no-privileged-containers
privilege-escalation no-privilege-escalation
wrong-registry only-our-registry
latest-tag no-latest-tag
no-limits resource-limits
LIST

blocks "Pod without seccomp (Pod Security Admission)" 1 'violates PodSecurity "restricted' \
  in_test "$MANIFESTS/tests/cluster/no-seccomp-pod.yaml"

if [ -n "$(k -n "$ns" get deployments,pods -o name | grep bad- || true)" ]; then
  fail "a refused workload exists in the cluster"
fi
echo "test-cluster: the cluster refuses every bad workload"
