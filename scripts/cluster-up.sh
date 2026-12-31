#!/usr/bin/env bash
# Creates a kind cluster with Gatekeeper and the policies in dry-run mode.
source "$(dirname "$0")/cluster-lib.sh"
"$ROOT/scripts/install-cluster-tools.sh"

if ! kind get clusters 2>/dev/null | grep -qx "$CLUSTER"; then
  kind create cluster --name "$CLUSTER" --image "$KIND_NODE" --kubeconfig "$KUBECONFIG" --wait 120s
fi

chart=$ROOT/.local/downloads/gatekeeper.tgz
fetch "https://open-policy-agent.github.io/gatekeeper/charts/gatekeeper-$GATEKEEPER_VERSION.tgz" "$GATEKEEPER_CHART_SHA256" "$chart"
# Create the namespace first, with the labels the chart would add in a hook job.
k apply -f "$ROOT/cluster/gatekeeper-namespace.yaml"
h upgrade --install gatekeeper "$chart" --namespace gatekeeper-system \
  --values "$ROOT/cluster/gatekeeper-values.yaml" --wait --timeout 5m

"$ROOT/scripts/apply-policies.sh" dryrun
k apply -f "$ROOT/k8s/namespace.yaml"
echo "cluster $CLUSTER is ready; policies are in dry-run"
