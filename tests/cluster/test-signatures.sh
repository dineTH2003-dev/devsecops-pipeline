#!/usr/bin/env bash
# Proves that only images built by our release workflow may run.
source "$(dirname "$0")/../gates/lib.sh"
source "$ROOT/scripts/cluster-lib.sh"
ns=signature-test
cleanup() {
  rm -rf "$WORK"
  k delete clusterimagepolicy signed-by-another-workflow --ignore-not-found >/dev/null
  k delete namespace "$ns" --ignore-not-found --wait=false >/dev/null
}
trap cleanup EXIT
# A separate namespace, so that only the signature check can refuse these Pods.
k create namespace "$ns" >/dev/null
k label namespace "$ns" policy.sigstore.dev/include=true >/dev/null

try() { # try <image>
  sed -e "s/namespace: demo/namespace: $ns/" -e "s|image: .*|image: $1|" "$MANIFESTS/tests/cluster/no-seccomp-pod.yaml" |
    k apply --dry-run=server -f -
}
ours=$(sed -nE 's/^ +image: *//p' "$MANIFESTS/k8s/deployment.yaml")

accepts "image from our release workflow" try "$ours"
blocks "image without our attestation" 1 "failed policy: built-by-our-release-workflow" \
  try registry.k8s.io/pause:3.10@sha256:ee6521f290b2168b6e0935a181d4cff9be1ac3f505666ef0e3c98fae8199917a

# The signature is genuine, but this policy expects another workflow. It must
# fail, or anyone with a GitHub workflow could sign images for this cluster.
sed -e 's/name: built-by-our-release-workflow/name: signed-by-another-workflow/' \
  -e 's|workflows/release.yml@|workflows/other.yml@|' "$MANIFESTS/cluster/image-policy.yaml" | k apply -f - >/dev/null
refused() { ! try "$ours"; }
until_ok 30 "the second policy to load" refused
blocks "genuine signature from another workflow" 1 "no matching CertificateIdentity found.*other.yml" try "$ours"

[ "$(k get namespace demo -o jsonpath='{.metadata.labels.policy\.sigstore\.dev/include}')" = true ] ||
  { echo "FAIL  the demo namespace does not enforce signatures"; exit 1; }
echo "test-signatures: only our own images may run"
