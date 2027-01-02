#!/usr/bin/env bash
# Manages the temporary EKS cluster from a laptop. CI never runs this.
# Usage: eks.sh plan | up | status | down
source "$(dirname "$0")/lib.sh"
source "$ROOT/scripts/aws-lib.sh"
stack=$ROOT/infra/cluster
plan=$local_state/cluster.tfplan
name=devsecops-demo
kubeconfig=$ROOT/.local/kubeconfig-eks
terraform() { "$ROOT/.local/bin/terraform" -chdir="$stack" "$@"; }

init() {
  [ -f "$local_state/backend.hcl" ] || die "create the foundation first: make aws-foundation-plan"
  "$ROOT/scripts/install-terraform.sh"
  local bucket
  bucket=$(sed -nE 's/^bucket *= *"([^"]+)".*/\1/p' "$local_state/backend.hcl")
  terraform init -input=false -lockfile=readonly -reconfigure \
    -backend-config="bucket=$bucket" -backend-config="region=$region" >/dev/null
  address=$(curl -4 -sSf --max-time 10 https://checkip.amazonaws.com)
  export TF_VAR_account_id=$account TF_VAR_region=$region TF_VAR_operator_cidr=$address/32
}

# Prices for ap-south-1, read from the AWS price list in January 2027.
cost() {
  cat <<'TEXT'
Cost while the cluster exists (ap-south-1, US dollars):
  EKS control plane            0.100 an hour
  2 x t3.medium                0.090 an hour
  NAT gateway                  0.056 an hour, plus 0.056 per GB
  Public address and disks     about 0.010 an hour
  Total                        about 0.26 an hour, 6 a day, 190 a month
TEXT
}

# Everything in this region that can cost money, whoever created it.
# A question that AWS does not answer must never look like "nothing found".
ask() { # ask <label> <aws arguments>
  local label=$1 out; shift
  out=$(aws "$@" --output text) || die "AWS did not answer: $label. Nothing is proven; try again"
  sed -E '/^(None)?$/d' <<<"$out" | sed "s/^/$label: /"
}
list_resources() {
  ask "EKS cluster" eks list-clusters --query 'clusters[].[@]'
  ask "instance" ec2 describe-instances --filters Name=instance-state-name,Values=pending,running,stopping,stopped \
    --query 'Reservations[].Instances[].[InstanceId]'
  ask "NAT gateway" ec2 describe-nat-gateways --filter Name=state,Values=pending,available,deleting,failed \
    --query 'NatGateways[].[NatGatewayId,State]'
  ask "public address" ec2 describe-addresses --query 'Addresses[].[AllocationId]'
  ask "disk" ec2 describe-volumes --query 'Volumes[].[VolumeId,State]'
  ask "network interface" ec2 describe-network-interfaces --query 'NetworkInterfaces[].[NetworkInterfaceId,Status]'
  ask "load balancer" elbv2 describe-load-balancers --query 'LoadBalancers[].[LoadBalancerName]'
  ask "load balancer" elb describe-load-balancers --query 'LoadBalancerDescriptions[].[LoadBalancerName]'
  ask "network" ec2 describe-vpcs --filters Name=tag:Project,Values=devsecops-pipeline --query 'Vpcs[].[VpcId]'
  ask "log group" logs describe-log-groups --query "logGroups[?contains(logGroupName,'$name')].[logGroupName]"
}

case ${1:-} in
  plan)
    init
    echo "profile $profile, account $account, region $region"
    echo "the Kubernetes API will accept only your current address"
    terraform plan -input=false -out="$plan"
    cost
    ;;
  up)
    [ -f "$plan" ] || die "no saved plan: run make aws-plan and read it first"
    cost
    if [ "${CONFIRM:-}" != yes ]; then
      read -rp "Apply the saved plan in account $account? Type yes: " answer
      [ "$answer" = yes ] || die "nothing was applied"
    fi
    init
    terraform apply -input=false "$plan" || die "the apply stopped halfway and may cost money: run make aws-down"
    rm -f "$plan"
    rm -f "$kubeconfig"
    aws eks update-kubeconfig --name "$name" --alias "eks-$name" --kubeconfig "$kubeconfig" >/dev/null
    # The file names the sign-in profile and holds no credentials.
    "$ROOT/scripts/install-cluster-tools.sh"
    "$ROOT/.local/bin/kubectl" --kubeconfig "$kubeconfig" --context "eks-$name" config set-credentials \
      "$("$ROOT/.local/bin/kubectl" --kubeconfig "$kubeconfig" config view --minify -o jsonpath='{.contexts[0].context.user}')" \
      --exec-api-version=client.authentication.k8s.io/v1beta1 --exec-command=aws \
      --exec-arg=--region,"$region",--profile,"$profile",eks,get-token,--cluster-name,"$name",--output,json >/dev/null
    echo "the cluster is running and costs about 0.26 dollars an hour until make aws-down"
    ;;
  status)
    found=$(list_resources)
    if [ -z "$found" ]; then echo "only the foundation exists: nothing is billed by the hour"; exit 0; fi
    echo "$found"
    cost
    ;;
  down)
    init
    if [ -f "$kubeconfig" ]; then
      # Kubernetes objects can own load balancers and disks that Terraform does not know.
      export KUBECONFIG=$kubeconfig
      for kind in services persistentvolumeclaims; do
        "$ROOT/.local/bin/kubectl" --context "eks-$name" --request-timeout=20s get "$kind" -A -o json 2>/dev/null |
          jq -r '.items[] | select(.kind == "PersistentVolumeClaim" or .spec.type == "LoadBalancer") | "\(.metadata.namespace) \(.metadata.name)"' |
          while read -r namespace object; do
            "$ROOT/.local/bin/kubectl" --context "eks-$name" -n "$namespace" delete "$kind" "$object" --timeout=120s
          done || echo "the cluster did not answer; continuing with the destroy"
      done
    fi
    terraform destroy -input=false -auto-approve
    rm -rf "$kubeconfig" "$plan" "$ROOT/.local/eks"
    found=$(list_resources)
    [ -z "$found" ] || { echo "STILL IN AWS:"; echo "$found"; exit 1; }
    echo "the cluster is gone; only the foundation is left"
    ;;
  *) die "usage: eks.sh plan | up | status | down" ;;
esac
