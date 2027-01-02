#!/usr/bin/env bash
# Checks Terraform without AWS access: formatting, validity, misconfiguration.
# Usage: scan-terraform.sh [folder] [fmt|validate|exceptions|config]
source "$(dirname "$0")/lib.sh"
target=$(existing "${1:-$ROOT/infra}")
only=${2:-all}
[ -n "$(find "$target" -name '*.tf' -not -path '*/.terraform/*' -print -quit)" ] || die "no .tf files in $target"
terraform=$ROOT/.local/bin/terraform
# These checks never sign in to AWS, even on a laptop that is signed in.
unset "${!AWS_@}"
export AWS_EC2_METADATA_DISABLED=true CHECKPOINT_DISABLE=1 TF_IN_AUTOMATION=1

fmt() {
  echo "== terraform fmt"
  "$terraform" fmt -check -diff -recursive "$target"
}
validate() {
  echo "== terraform validate"
  export TF_PLUGIN_CACHE_DIR=$ROOT/.local/terraform-plugins
  mkdir -p "$TF_PLUGIN_CACHE_DIR" "$ROOT/.local/tmp"
  local stack
  while read -r stack; do
    echo "${stack#"$ROOT"/}"
    # A separate data folder keeps your real backend settings untouched.
    data=$(mktemp -d "$ROOT/.local/tmp/terraform.XXXXXX")
    trap 'rm -rf "$data"' EXIT
    TF_DATA_DIR=$data "$terraform" -chdir="$stack" init -backend=false -input=false -lockfile=readonly >/dev/null
    TF_DATA_DIR=$data "$terraform" -chdir="$stack" validate
    rm -rf "$data"
  done < <(find "$target" -name '*.tf' -not -path '*/.terraform/*' -printf '%h\n' | sort -u)
}
# An ignore comment must name one check and end within 90 days.
exceptions() {
  echo "== accepted risks in Terraform files"
  local today latest place expires bad=0 count=0
  today=$(date -u +%F)
  latest=$(date -u -d '+90 days' +%F)
  while IFS= read -r place; do
    count=$((count + 1))
    if [[ ! $place =~ :[[:space:]]*\#trivy:ignore:AWS-[0-9]{4}:exp:([0-9]{4}-[0-9]{2}-[0-9]{2})$ ]]; then
      echo "$place: must look like #trivy:ignore:AWS-0000:exp:2027-01-31"; bad=1; continue
    fi
    expires=${BASH_REMATCH[1]}
    if [[ $expires < $today ]]; then echo "$place: expired"; bad=1; fi
    if [[ $expires > $latest ]]; then echo "$place: expires more than 90 days from now"; bad=1; fi
  done < <(grep -rnE --include='*.tf' --exclude-dir=.terraform '(trivy|tfsec):ignore' "$target" || true)
  # Semgrep entries cannot expire, so each must follow a dated one and ends with it.
  local file
  while IFS= read -r file; do
    awk -v file="$file" '/nosem/ && previous !~ /^#trivy:ignore:AWS-[0-9]+:exp:/ {print file ":" NR ": nosemgrep must follow a dated trivy:ignore line"; bad=1}
      {previous=$0} END {exit bad}' "$file" || bad=1
  done < <(grep -rlE --include='*.tf' --exclude-dir=.terraform 'nosem' "$target" || true)
  [ "$bad" -eq 0 ] || return 1
  echo "$count accepted risk(s), all valid"
}
config() {
  echo "== trivy config: known misconfigurations"
  mkdir -p "$ROOT/.local/trivy-config"
  if [ -n "${SARIF_DIR:-}" ]; then
    trivy_config --exit-code 0 --format sarif --output /sarif/trivy-terraform.sarif
  fi
  trivy_config --severity MEDIUM,HIGH,CRITICAL --exit-code 1
}
trivy_config() {
  scanner --volume "$target:/$(basename "$target"):ro" --volume "$ROOT/.local/trivy-config:/cache" "${sarif[@]}" "$TRIVY" \
    config --cache-dir /cache --quiet --misconfig-scanners terraform --skip-dirs '**/.terraform' --skip-files '**/*.tfvars' "$@" "/$(basename "$target")"
}
if [[ $only =~ ^(all|fmt|validate)$ ]]; then "$ROOT/scripts/install-terraform.sh"; fi
case $only in
  all) fmt; validate; exceptions; config ;;
  fmt | validate | exceptions | config) "$only" ;;
  *) die "unknown check: $only" ;;
esac
