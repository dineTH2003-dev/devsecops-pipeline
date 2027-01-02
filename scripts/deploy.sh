#!/usr/bin/env bash
# Deploys the service to the cluster and waits until it answers.
source "$(dirname "$0")/cluster-lib.sh"
k apply -f "$MANIFESTS/k8s/service.yaml" -f "$MANIFESTS/k8s/deployment.yaml"
k -n demo rollout status deployment/shipping-quote --timeout=120s
until_ok 30 "the service to answer" k get --raw /api/v1/namespaces/demo/services/shipping-quote:http/proxy/healthz
k get --raw '/api/v1/namespaces/demo/services/shipping-quote:http/proxy/quote?zone=regional&weightKg=2'
echo
