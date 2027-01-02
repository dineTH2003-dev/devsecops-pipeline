#!/usr/bin/env bash
# Deletes the demo cluster and its local files. Touches no other cluster.
source "$(dirname "$0")/cluster-lib.sh"
[ "$TARGET" = kind ] || die "this command is only for the kind cluster"
"$ROOT/scripts/install-cluster-tools.sh"
kind delete cluster --name "$CLUSTER" --kubeconfig "$KUBECONFIG"
rm -f "$KUBECONFIG" "$ROOT/.local/audit.txt"
if docker ps --all --format '{{.Names}}' | grep -q "^$CLUSTER-"; then die "containers were left behind"; fi
# kind leaves its network behind. Keep it if you have other kind clusters.
if [ -z "$(kind get clusters 2>/dev/null)" ] && docker network inspect kind >/dev/null 2>&1; then
  docker network rm kind >/dev/null
fi
echo "cluster $CLUSTER is gone"
