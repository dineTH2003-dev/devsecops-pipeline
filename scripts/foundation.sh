#!/usr/bin/env bash
# Plans and applies infra/foundation from a laptop. CI never runs this.
# Usage: foundation.sh plan | apply
# "apply" runs only the plan that "plan" saved, so what you read is what you get.
source "$(dirname "$0")/lib.sh"
source "$ROOT/scripts/aws-lib.sh"
stack=$ROOT/infra/foundation
backend=$local_state/backend.hcl
plan=$local_state/foundation.tfplan
bootstrap=$stack/bootstrap_override.tf
terraform() { "$ROOT/.local/bin/terraform" -chdir="$stack" "$@"; }
"$ROOT/scripts/install-terraform.sh"
echo "profile $profile, account $account, region $region"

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
