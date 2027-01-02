#!/usr/bin/env bash
# Reports on what is running now. Information only: it is not a gate, because
# "trivy k8s" is still experimental. Access rules are left out: the findings are
# almost all about roles built into Kubernetes.
source "$(dirname "$0")/cluster-lib.sh"
[ "$TARGET" = kind ] || die "this command is only for the kind cluster"
echo "== Gatekeeper audit: running workloads that break a policy"
code=0
"$ROOT/scripts/check-audit.sh" || code=$?
[ "$code" -le 1 ] || die "the audit could not be read"

echo
echo "== Trivy: workload misconfigurations"
mkdir -p "$ROOT/.local/trivy-k8s"
(umask 077; kind get kubeconfig --internal --name "$CLUSTER" >"$ROOT/.local/kubeconfig-internal")
trap 'rm -f "$ROOT/.local/kubeconfig-internal"' EXIT
# No node collector: it would start an extra, unpinned Pod in the cluster.
scanner --network=kind --volume "$ROOT/.local/kubeconfig-internal:/kubeconfig:ro" \
  --volume "$ROOT/.local/trivy-k8s:/cache" "$TRIVY" \
  k8s --kubeconfig /kubeconfig --cache-dir /cache --quiet --report summary \
  --scanners misconfig --skip-images --disable-node-collector "$CONTEXT"
