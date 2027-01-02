#!/usr/bin/env bash
# Plans and applies infra/foundation from a laptop. CI never runs this.
# Usage: foundation.sh plan | apply
# "apply" runs only the plan that "plan" saved, so what you read is what you get.
source "$(dirname "$0")/lib.sh"
umask 077 # plans and state can hold personal values
stack=$ROOT/infra/foundation
local_state=$ROOT/.local/aws
backend=$local_state/backend.hcl
plan=$local_state/foundation.tfplan
bootstrap=$stack/bootstrap_override.tf
terraform() { "$ROOT/.local/bin/terraform" -chdir="$stack" "$@"; }

[ -f "$stack/terraform.tfvars" ] || die "copy infra/foundation/terraform.tfvars.example to terraform.tfvars and fill it in"
"$ROOT/scripts/install-terraform.sh"
mkdir -p "$local_state"
region=$(sed -nE 's/^region *= *"([^"]+)".*/\1/p' "$stack/terraform.tfvars")
account=$(sed -nE 's/^account_id *= *"([^"]+)".*/\1/p' "$stack/terraform.tfvars")

# This project has its own profile and ignores AWS_PROFILE, which may belong to another project.
# Short-lived credentials from "aws login", held in memory only.
unset "${!AWS_@}"
profile=${DEVSECOPS_AWS_PROFILE:-devsecops}
credentials=$(aws configure export-credentials --profile "$profile" --format env) ||
  die "not signed in: run aws login --profile $profile"
eval "$credentials"
unset credentials
export AWS_REGION=$region CHECKPOINT_DISABLE=1
actual=$(aws sts get-caller-identity --query Account --output text)
[ "$actual" = "$account" ] || die "signed in to account $actual, but terraform.tfvars names $account"
echo "profile $profile, account $actual, region $region"

use_backend() {
  if [ -f "$backend" ]; then
    rm -f "$bootstrap"
    terraform init -input=false -lockfile=readonly -reconfigure -backend-config="$backend" >/dev/null
  else
    # First run: the state bucket does not exist yet, so the state starts in a local file.
    printf 'terraform {\n  backend "local" {\n    path = "%s"\n  }\n}\n' "$local_state/bootstrap.tfstate" >"$bootstrap"
    terraform init -input=false -lockfile=readonly -reconfigure >/dev/null
  fi
}

case ${1:-} in
  plan)
    use_backend
    terraform plan -input=false -out="$plan"
    ;;
  apply)
    [ -f "$plan" ] || die "no saved plan: run make aws-foundation-plan first"
    terraform apply -input=false "$plan"
    rm -f "$plan"
    if [ ! -f "$backend" ]; then
      bucket=$(terraform output -raw state_bucket)
      printf 'bucket = "%s"\nkey    = "foundation/terraform.tfstate"\nregion = "%s"\n' "$bucket" "$region" >"$backend.new"
      rm -f "$bootstrap"
      terraform init -input=false -lockfile=readonly -migrate-state -force-copy -backend-config="$backend.new"
      [ "$(terraform output -raw state_bucket)" = "$bucket" ] || die "the state did not reach the bucket; the local copy is in $local_state"
      mv "$backend.new" "$backend"
      rm -f "$local_state"/bootstrap.tfstate*
      echo "state moved to the bucket"
    fi
    ;;
  *) die "usage: foundation.sh plan | apply" ;;
esac
