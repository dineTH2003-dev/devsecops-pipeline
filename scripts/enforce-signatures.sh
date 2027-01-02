#!/usr/bin/env bash
# Installs Sigstore policy-controller and accepts only images that our release
# workflow built. Needs a cluster from cluster-up.sh.
source "$(dirname "$0")/cluster-lib.sh"
chart=$ROOT/.local/downloads/policy-controller.tgz
fetch "https://github.com/sigstore/helm-charts/releases/download/policy-controller-$POLICY_CONTROLLER_CHART/policy-controller-$POLICY_CONTROLLER_CHART.tgz" \
  "$POLICY_CONTROLLER_CHART_SHA256" "$chart"
# --no-hooks: the chart's only hook is an uninstall job with an unpinned image.
h upgrade --install policy-controller "$chart" --namespace cosign-system --create-namespace \
  --values "$MANIFESTS/cluster/policy-controller-values.yaml" --no-hooks --wait --timeout 5m
until_ok 60 "the image policy to be accepted" k apply -f "$MANIFESTS/cluster/image-policy.yaml"
k apply -f "$MANIFESTS/k8s/namespace.yaml"
