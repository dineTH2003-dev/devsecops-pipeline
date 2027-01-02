# Signs in to the one AWS account of this project. Source it after lib.sh.
# shellcheck shell=bash
umask 077 # plans, state and kubeconfig can hold personal values
local_state=$ROOT/.local/aws
settings=$ROOT/infra/foundation/terraform.tfvars
[ -f "$settings" ] || die "copy infra/foundation/terraform.tfvars.example to terraform.tfvars and fill it in"
mkdir -p "$local_state"
region=$(sed -nE 's/^region *= *"([^"]+)".*/\1/p' "$settings")
account=$(sed -nE 's/^account_id *= *"([^"]+)".*/\1/p' "$settings")

# This project has its own profile and ignores AWS_PROFILE, which may belong to another project.
# Short-lived credentials from "aws login", held in memory only.
unset "${!AWS_@}"
profile=${DEVSECOPS_AWS_PROFILE:-devsecops}
credentials=$(aws configure export-credentials --profile "$profile" --format env) ||
  die "not signed in: run aws login --profile $profile"
eval "$credentials"
unset credentials
# Both stacks use the same provider, so download it once.
export TF_PLUGIN_CACHE_DIR=$ROOT/.local/terraform-plugins
mkdir -p "$TF_PLUGIN_CACHE_DIR"
export AWS_REGION=$region AWS_PAGER="" CHECKPOINT_DISABLE=1
actual=$(aws sts get-caller-identity --query Account --output text)
[ "$actual" = "$account" ] || die "signed in to account $actual, but terraform.tfvars names $account"
