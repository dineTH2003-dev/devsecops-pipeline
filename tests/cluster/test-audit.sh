#!/usr/bin/env bash
# Admission control sees only new objects. Proves that the audit finds a workload
# that was created before the policy that forbids it.
source "$(dirname "$0")/../gates/lib.sh"
source "$ROOT/scripts/cluster-lib.sh"
ns=audit-test
cleanup() {
  rm -rf "$WORK"
  k delete namespace "$ns" --ignore-not-found --wait=true >/dev/null 2>&1 || true
  k apply -k "$MANIFESTS/policies/constraints" >/dev/null
}
trap cleanup EXIT

accepts "audit of a clean cluster" "$ROOT/scripts/check-audit.sh"

k delete -f "$MANIFESTS/policies/constraints/no-latest-tag.yaml" >/dev/null
k create namespace "$ns" >/dev/null
# The image does not need to exist: the Pod object is what the audit reads.
sed -e "s/namespace: demo/namespace: $ns/" -e 's/bad-no-seccomp/older-than-policy/' -e 's/shipping-quote@.*/shipping-quote:latest/' \
  "$MANIFESTS/tests/cluster/no-seccomp-pod.yaml" >"$WORK/pod.yaml"
until_ok 30 "the policy to be removed" k apply -f "$WORK/pod.yaml"
"$ROOT/scripts/apply-policies.sh" deny >/dev/null

blocks "workload older than its policy" 1 "no-latest-tag.*Pod $ns/older-than-policy" "$ROOT/scripts/check-audit.sh"
k delete namespace "$ns" --wait=true >/dev/null
accepts "audit after the workload is removed" "$ROOT/scripts/check-audit.sh"
