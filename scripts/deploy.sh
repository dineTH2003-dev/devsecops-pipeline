#!/usr/bin/env bash
# Deploys the service to the kind cluster and waits until it answers.
# Usage: deploy.sh [locally built image to load first]
source "$(dirname "$0")/cluster-lib.sh"
image=$(k create --dry-run=client -f "$ROOT/k8s/deployment.yaml" -o jsonpath='{.spec.template.spec.containers[0].image}')
if [ -n "${1:-}" ]; then
  docker tag "$1" "$image"
  kind load docker-image "$image" --name "$CLUSTER"
fi
k apply -f "$ROOT/k8s/namespace.yaml"
k apply -f "$ROOT/k8s/service.yaml" -f "$ROOT/k8s/deployment.yaml"
k -n demo rollout status deployment/shipping-quote --timeout=120s
until_ok 30 "the service to answer" k get --raw /api/v1/namespaces/demo/services/shipping-quote:http/proxy/healthz
k get --raw '/api/v1/namespaces/demo/services/shipping-quote:http/proxy/quote?zone=regional&weightKg=2'
echo
