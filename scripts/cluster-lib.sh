# Shared by the cluster scripts. Source it; do not run it.
# shellcheck shell=bash
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
# shellcheck source=../cluster/versions.env
source "$ROOT/cluster/versions.env"

# Safety: never read the developer's own kubeconfig, and always name the context.
# These scripts cannot reach any cluster except the one they create.
export KUBECONFIG=$ROOT/.local/kubeconfig
CLUSTER=${CLUSTER:-devsecops-demo}
CONTEXT=kind-$CLUSTER
BIN=$ROOT/.local/bin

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
