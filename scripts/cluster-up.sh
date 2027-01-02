#!/usr/bin/env bash
# Installs Gatekeeper and the policies in dry-run mode. Creates the cluster first for kind.
source "$(dirname "$0")/cluster-lib.sh"
"$ROOT/scripts/install-cluster-tools.sh"

if [ "$TARGET" = kind ] && ! kind get clusters 2>/dev/null | grep -qx "$CLUSTER"; then
  kind create cluster --name "$CLUSTER" --image "$KIND_NODE" --kubeconfig "$KUBECONFIG" --wait 120s
fi

chart=$ROOT/.local/downloads/gatekeeper.tgz
fetch "https://open-policy-agent.github.io/gatekeeper/charts/gatekeeper-$GATEKEEPER_VERSION.tgz" "$GATEKEEPER_CHART_SHA256" "$chart"
# Create the namespace first, with the labels the chart would add in a hook job.
k apply -f "$MANIFESTS/cluster/gatekeeper-namespace.yaml"
h upgrade --install gatekeeper "$chart" --namespace gatekeeper-system \
  --values "$MANIFESTS/cluster/gatekeeper-values.yaml" --wait --timeout 5m

"$ROOT/scripts/apply-policies.sh" dryrun
k apply -f "$MANIFESTS/k8s/namespace.yaml"
echo "cluster $CLUSTER is ready; policies are in dry-run"
