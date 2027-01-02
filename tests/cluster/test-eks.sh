#!/usr/bin/env bash
# Checks that only make sense on EKS: images in ECR, and the node's AWS credentials.
source "$(dirname "$0")/../gates/lib.sh"
export TARGET=eks
source "$ROOT/scripts/cluster-lib.sh"
source "$ROOT/scripts/aws-lib.sh"
trap 'rm -rf "$WORK"; k -n demo delete pod metadata-probe --ignore-not-found --wait=false >/dev/null' EXIT
ours=$(sed -nE 's/^ +image: *//p' "$MANIFESTS/k8s/deployment.yaml")

[[ $ours == "$REGISTRY"/shipping-quote@sha256:2ecd99eada18ecf4cef439706a85710d585175516b1cf74dbcdc6c7a0c4322ad* ]] || fail "the deployment does not use ECR"
running=$(k -n demo get pods -l app.kubernetes.io/name=shipping-quote -o json | jq -r '.items[].status.containerStatuses[] | select(.ready) | .image' | sort -u)
[ "$running" = "$ours" ] || fail "the running image is '$running', expected $ours"
echo "ok    accepted: the released image runs from ECR"

# An image in our own ECR repository that our workflow never attested.
oras=$(sed -nE 's/^ *ORAS_IMAGE: *//p' "$ROOT/.github/workflows/release.yml")
unattested=$(aws ecr describe-images --repository-name shipping-quote --image-ids imageTag=test-unattested \
  --query 'imageDetails[0].imageDigest' --output text 2>/dev/null) || {
  aws ecr get-login-password | docker run --interactive --rm --tmpfs /auth --entrypoint sh --env REGISTRY="$REGISTRY" "$oras" -euc '
    oras login --registry-config /auth/config --username AWS --password-stdin "$REGISTRY"
    oras cp --no-tty --platform linux/amd64 --to-registry-config /auth/config \
      registry.k8s.io/pause:3.10@sha256:ee6521f290b2168b6e0935a181d4cff9be1ac3f505666ef0e3c98fae8199917a \
      "$REGISTRY/shipping-quote:test-unattested"' >"$WORK/out" 2>&1 || fail "could not store the unattested sample"
  unattested=$(aws ecr describe-images --repository-name shipping-quote --image-ids imageTag=test-unattested \
    --query 'imageDetails[0].imageDigest' --output text)
}
pod() { sed -e "s/bad-no-seccomp/$1/" -e "s|image: .*|image: $2|" \
  -e 's/runAsUser: 65532/&\n    seccompProfile: {type: RuntimeDefault}/' \
  -e 's/allowPrivilegeEscalation: false/&\n        capabilities: {drop: [ALL]}/' "$MANIFESTS/tests/cluster/no-seccomp-pod.yaml"; }
try() { pod "$1" "$2" | k apply --dry-run=server -f -; }
accepts "our attested image, same Pod" try attested "$ours"
blocks "image in our ECR repository without an attestation" 1 "failed policy: built-by-our-release-workflow" \
  try unattested "$REGISTRY/shipping-quote@$unattested"

# The node answers this address to itself. A Pod must get no token from it.
probe='fetch("http://169.254.169.254/latest/api/token",{method:"PUT",headers:{"X-aws-ec2-metadata-token-ttl-seconds":"60"},signal:AbortSignal.timeout(8000)}).then(r=>console.log("REACHED "+r.status),e=>console.log("REFUSED "+e.name))'
pod metadata-probe "$ours" >"$WORK/probe.yaml"
cat >>"$WORK/probe.yaml" <<YAML
      command: ["/nodejs/bin/node", "-e", '$probe']
  restartPolicy: Never
YAML
k apply -f "$WORK/probe.yaml" >/dev/null
until_ok 60 "the probe to finish" k -n demo wait --for=jsonpath='{.status.phase}'=Succeeded --timeout=1s pod/metadata-probe
k -n demo logs metadata-probe >"$WORK/out"
grep -q '^REFUSED TimeoutError' "$WORK/out" || fail "a Pod reached the node's metadata service"
echo "ok    blocked:  a Pod asking for the node's AWS credentials"
echo "test-eks: done"
