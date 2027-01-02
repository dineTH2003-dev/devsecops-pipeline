#!/usr/bin/env bash
# Puts the pinned Terraform in .local/bin. Your own Terraform is not changed.
source "$(dirname "$0")/cluster-lib.sh"
# shellcheck source=../infra/versions.env
source "$ROOT/infra/versions.env"
[ "$(uname -sm)" = "Linux x86_64" ] || die "only the Linux x86_64 checksum is recorded in infra/versions.env"
archive=$ROOT/.local/downloads/terraform.zip
fetch "https://releases.hashicorp.com/terraform/$TERRAFORM_VERSION/terraform_${TERRAFORM_VERSION}_linux_amd64.zip" "$TERRAFORM_SHA256" "$archive"
mkdir -p "$BIN"
unzip -qo "$archive" terraform -d "$BIN"
