#!/usr/bin/env bash
# Every container image must be pinned to a digest. zizmor checks the actions.
# Usage: check-pins.sh [repository root]
source "$(dirname "$0")/lib.sh"
target=$(existing "${1:-$ROOT}")
cd "$target"
bad=0
report() { echo "not pinned to a digest: $1"; bad=1; }

for file in app/Dockerfile tools.env cluster/versions.env cluster/gatekeeper-values.yaml k8s/deployment.yaml; do [ -f "$file" ] || die "missing $target/$file"; done

# A FROM line may name an earlier stage instead of an image.
stages=$(awk 'toupper($1)=="FROM" && toupper($(NF-1))=="AS" {print $NF}' app/Dockerfile)
while read -r image; do
  [[ $image =~ @sha256:[0-9a-f]{64}$ ]] || grep -qxF -- "$image" <<<"$stages" || report "app/Dockerfile: $image"
done < <(awk 'toupper($1)=="FROM" {i=2; while ($i ~ /^--/) i++; print $i}' app/Dockerfile)

while IFS='=' read -r key image; do
  [[ -z $key || $key == \#* ]] && continue
  [[ $image =~ @sha256:[0-9a-f]{64}$ ]] || report "tools.env: $key"
done <tools.env

node=$(sed -n 's/^KIND_NODE=//p' cluster/versions.env)
[[ $node =~ @sha256:[0-9a-f]{64}$ ]] || report "cluster/versions.env: KIND_NODE"
while read -r tag; do
  [[ $tag =~ @sha256:[0-9a-f]{64}$ ]] || report "cluster/gatekeeper-values.yaml: $tag"
done < <(sed -nE 's/^ *(release|tag): *//p' cluster/gatekeeper-values.yaml)

while read -r image; do
  [[ $image =~ @sha256:[0-9a-f]{64}$ ]] || report "k8s: $image"
done < <(grep -rhE '^ *(- )?image:' k8s | awk '{print $NF}')

# Images that a workflow runs are named in variables ending in _IMAGE.
while read -r image; do
  [[ $image =~ @sha256:[0-9a-f]{64}$ ]] || report ".github/workflows: $image"
done < <(grep -rhE '^ *[A-Z]+_IMAGE:' .github/workflows 2>/dev/null | awk '{print $2}')

[ "$bad" -eq 0 ] || exit 1
echo "every image is pinned to a digest"
