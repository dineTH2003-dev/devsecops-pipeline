#!/usr/bin/env bash
# Deletes the demo cluster and its local files. Touches no other cluster.
source "$(dirname "$0")/cluster-lib.sh"
"$ROOT/scripts/install-cluster-tools.sh"
kind delete cluster --name "$CLUSTER" --kubeconfig "$KUBECONFIG"
rm -f "$KUBECONFIG" "$ROOT/.local/audit.txt"
if docker ps --all --format '{{.Names}}' | grep -q "^$CLUSTER-"; then die "containers were left behind"; fi
echo "cluster $CLUSTER is gone"
