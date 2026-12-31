#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
accepts "the service's Dockerfile" "$SCRIPTS/scan-dockerfile.sh"
blocks "Dockerfile with a floating tag" 1 DL3007 "$SCRIPTS/scan-dockerfile.sh" "$GATES/container/bad.Dockerfile"
blocks "Dockerfile that runs as root" 1 DL3002 "$SCRIPTS/scan-dockerfile.sh" "$GATES/container/bad.Dockerfile"

accepts "every image pinned" "$SCRIPTS/check-pins.sh"
mkdir -p "$WORK/unpinned/app"
cp "$GATES/container/bad.Dockerfile" "$WORK/unpinned/app/Dockerfile"
cp "$ROOT/tools.env" "$WORK/unpinned/"
cp -r "$ROOT/cluster" "$ROOT/k8s" "$WORK/unpinned/"
blocks "image without a digest" 1 "app/Dockerfile: node:latest" "$SCRIPTS/check-pins.sh" "$WORK/unpinned"

tag=shipping-quote-gate-test
trap 'rm -rf "$WORK"; docker image rm --force "$tag:good" "$tag:outdated" >/dev/null 2>&1 || true' EXIT
accepts "build of the service image" "$SCRIPTS/build-image.sh" "$ROOT/app/Dockerfile" "$tag:good" "$WORK/good.tar"
accepts "the service image" "$SCRIPTS/scan-image.sh" "$WORK/good.tar"
accepts "build on an outdated base" "$SCRIPTS/build-image.sh" "$GATES/container/outdated.Dockerfile" "$tag:outdated" "$WORK/outdated.tar"
blocks "image on an outdated base" 1 "CVE-[0-9]+-[0-9]+ +\| +(HIGH|CRITICAL)|CVE-.*(HIGH|CRITICAL)" "$SCRIPTS/scan-image.sh" "$WORK/outdated.tar"
blocks "missing image file" 2 "no such path" "$SCRIPTS/scan-image.sh" "$WORK/none.tar"
