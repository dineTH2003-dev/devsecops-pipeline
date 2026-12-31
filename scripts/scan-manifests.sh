#!/usr/bin/env bash
# Checks Kubernetes manifests without a cluster: schema, misconfiguration, policy.
# Usage: scan-manifests.sh [folder or file] [schema|config|policy]
source "$(dirname "$0")/lib.sh"
# shellcheck source=../cluster/versions.env
source "$ROOT/cluster/versions.env"
KUBERNETES_VERSION=${KUBECTL_VERSION#v}
target=$(existing "${1:-$ROOT/k8s}")
only=${2:-all}
# A single file must keep its name: gator reads only paths ending in .yaml.
# The folder keeps its name too, so that reports show paths such as k8s/service.yaml.
mount=/manifests/$(basename "$target")
[ -n "$(find "$target" -name '*.yaml' -print -quit)" ] || die "no .yaml files in $target"
mkdir -p "$ROOT/.local/trivy-config"

schema() {
  echo "== kubeconform: valid Kubernetes $KUBERNETES_VERSION objects"
  scanner --volume "$target:$mount:ro" "$KUBECONFORM" \
    -strict -summary -kubernetes-version "$KUBERNETES_VERSION" /manifests
}
config() {
  echo "== trivy config: known misconfigurations"
  if [ -n "${SARIF_DIR:-}" ]; then
    trivy_config --exit-code 0 --format sarif --output /sarif/trivy-config.sarif
  fi
  trivy_config --severity MEDIUM,HIGH,CRITICAL --exit-code 1
}
trivy_config() {
  scanner --volume "$target:$mount:ro" --volume "$ROOT/.local/trivy-config:/cache" \
    --volume "$ROOT/policies/trivy:/data:ro" "${sarif[@]}" "$TRIVY" \
    config --cache-dir /cache --config-data /data --quiet "$@" /manifests
}
policy() {
  echo "== gator: the policies that the cluster enforces"
  "$ROOT/scripts/check-policies.sh"
  local files=() file
  for file in "$ROOT"/policies/constraints/*.yaml; do
    [ "$(basename "$file")" = kustomization.yaml ] || files+=("--filename=/policies/constraints/$(basename "$file")")
  done
  scanner --network=none --volume "$ROOT/policies:/policies:ro" --volume "$target:$mount:ro" "$GATOR" \
    test --filename=/policies/templates --filename=/policies/expansion.yaml "${files[@]}" \
    --filename=/manifests
  echo "gator: no violations"
}
case $only in
  all) schema; config; policy ;;
  schema | config | policy) "$only" ;;
  *) die "unknown check: $only" ;;
esac
