# Shared by the cluster scripts. Source it; do not run it.
# shellcheck shell=bash
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
# shellcheck source=../cluster/versions.env
source "$ROOT/cluster/versions.env"

# Safety: never read the developer's own kubeconfig, and always name the context.
# These scripts cannot reach any cluster except the ones that this project creates.
# TARGET is kind (default) or eks.
TARGET=${TARGET:-kind}
CLUSTER=${CLUSTER:-devsecops-demo}
BIN=$ROOT/.local/bin
case $TARGET in
  kind)
    export KUBECONFIG=$ROOT/.local/kubeconfig
    CONTEXT=kind-$CLUSTER
    MANIFESTS=$ROOT
    ;;
  eks)
    export KUBECONFIG=$ROOT/.local/kubeconfig-eks
    CONTEXT=eks-$CLUSTER
    # Copies of the same files that differ only in the registry. They are made here and not
    # committed, because the ECR address contains the AWS account ID.
    MANIFESTS=$ROOT/.local/eks
    settings=$ROOT/infra/foundation/terraform.tfvars
    [ -f "$settings" ] || die "missing $settings"
    REGISTRY=$(sed -nE 's/^account_id *= *"([0-9]{12})".*/\1/p' "$settings").dkr.ecr.$(sed -nE 's/^region *= *"([^"]+)".*/\1/p' "$settings").amazonaws.com
    [[ $REGISTRY =~ ^[0-9]{12}\.dkr\.ecr\.[a-z0-9-]+\.amazonaws\.com$ ]] || die "account_id or region is missing in $settings"
    if [ -z "${EKS_RENDERED:-}" ]; then
      rm -rf "$MANIFESTS"
      mkdir -p "$MANIFESTS"
      (cd "$ROOT" && cp -r --parents k8s policies tests/cluster tests/gates/manifests cluster "$MANIFESTS")
      grep -rlF 'ghcr.io/dineth2003-dev/' "$MANIFESTS" | xargs sed -i "s|ghcr.io/dineth2003-dev/|$REGISTRY/|g"
      export EKS_RENDERED=1 # once per run, not in every script it calls
    fi
    ;;
  *) die "TARGET must be kind or eks" ;;
esac

kind() { "$BIN/kind" "$@"; }
k() { "$BIN/kubectl" --context "$CONTEXT" "$@"; }
h() { "$BIN/helm" --kube-context "$CONTEXT" "$@"; }

# until_ok <seconds> <description> <command...>
until_ok() {
  local limit=$1 what=$2 end; shift 2
  end=$((SECONDS + limit))
  until "$@" >/dev/null 2>&1; do
    [ $SECONDS -lt $end ] || { "$@" || true; die "timed out after ${limit}s: $what"; }
    sleep 1
  done
}

# fetch <url> <sha256> <output>
fetch() {
  if ! echo "$2  $3" | sha256sum --check --status 2>/dev/null; then
    mkdir -p "$(dirname "$3")"
    curl --fail --silent --show-error --location --retry 3 --max-time 300 --output "$3.part" "$1"
    echo "$2  $3.part" | sha256sum --check --status || { rm -f "$3.part"; die "wrong checksum: $1"; }
    mv "$3.part" "$3"
  fi
}
