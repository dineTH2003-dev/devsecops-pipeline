#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
scan=$SCRIPTS/scan-terraform.sh
accepts "our Terraform" "$scan"
blocks "security group open to the internet" 1 "AWS-0107" "$scan" "$GATES/terraform/bad" config

mkdir "$WORK/format" "$WORK/invalid" "$WORK/empty"
printf 'variable "a" {\ntype=string\n}\n' >"$WORK/format/main.tf"
blocks "badly formatted file" 3 "type += string" "$scan" "$WORK/format" fmt
printf 'output "a" {\n  value = var.missing\n}\n' >"$WORK/invalid/main.tf"
blocks "reference to a missing variable" 1 "undeclared input variable" "$scan" "$WORK/invalid" validate
blocks "folder without Terraform" 2 "no .tf files" "$scan" "$WORK/empty"

# The state bucket's accepted risk covers that bucket only, and only until it expires.
mkdir "$WORK/other" "$WORK/expired" "$WORK/long" "$WORK/vague"
state=$ROOT/infra/foundation/state.tf
cp "$state" "$WORK/other/state.tf"
sed -n '/^resource "aws_s3_bucket_server_side_encryption_configuration"/,/^}/p' "$state" |
  sed 's/configuration" "state"/configuration" "other"/' >"$WORK/other/other.tf"
blocks "another bucket with the same weakness" 1 "AWS-0132" "$scan" "$WORK/other" config
grep -qE "^ *other\.tf:[0-9]" "$WORK/out" || fail "the finding is not about the other bucket"
if grep -qE "^ *state\.tf:[0-9]" "$WORK/out"; then fail "the accepted risk was still reported"; fi

yesterday=$(date -u -d yesterday +%F)
sed "s/:exp:.*/:exp:$yesterday/" "$state" >"$WORK/expired/state.tf"
blocks "expired accepted risk" 1 "expired" "$scan" "$WORK/expired" exceptions
blocks "the finding returns after the expiry date" 1 "AWS-0132" "$scan" "$WORK/expired" config
sed "s/:exp:.*/:exp:$(date -u -d '+1 year' +%F)/" "$state" >"$WORK/long/state.tf"
blocks "accepted risk valid for a year" 1 "more than 90 days" "$scan" "$WORK/long" exceptions
sed 's/:exp:.*//' "$state" >"$WORK/vague/state.tf"
blocks "accepted risk without an expiry date" 1 "must look like" "$scan" "$WORK/vague" exceptions

# The same for the demo cluster: another cluster with a public endpoint is still blocked.
mkdir "$WORK/cluster" "$WORK/undated"
sed -n '/^resource "aws_eks_cluster"/,/^}/p' "$ROOT/infra/cluster/cluster.tf" | sed 's/"this" {/"other" {/' >"$WORK/cluster/main.tf"
blocks "another cluster with a public endpoint" 1 "AWS-0040" "$scan" "$WORK/cluster" config
sed '/^#trivy:ignore/d' "$ROOT/infra/cluster/cluster.tf" >"$WORK/undated/main.tf"
blocks "Semgrep exception without an expiry date" 1 "must follow a dated" "$scan" "$WORK/undated" exceptions
