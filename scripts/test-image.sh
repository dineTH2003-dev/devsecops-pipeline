#!/usr/bin/env bash
# Runs the built image as strictly as Kubernetes does and checks that it answers.
# Usage: test-image.sh [image]
source "$(dirname "$0")/lib.sh"
id=$(docker run --detach --read-only --cap-drop=ALL --security-opt=no-new-privileges \
  --memory=128m --publish 127.0.0.1::8080 "${1:-shipping-quote:local}")
trap 'docker rm --force "$id" >/dev/null' EXIT
[ "$(docker inspect --format '{{.Config.User}}' "$id")" = 65532:65532 ] || die "the image must run as 65532:65532"
address=$(docker port "$id" 8080/tcp | head -1)
curl --fail --silent --show-error --retry 10 --retry-delay 1 --retry-all-errors --max-time 5 "http://$address/healthz"
echo
curl --fail --silent --show-error --max-time 5 "http://$address/quote?zone=regional&weightKg=2"
echo
