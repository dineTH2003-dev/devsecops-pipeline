#!/usr/bin/env bash
# Puts pinned kind, kubectl and helm in .local/bin. Changes nothing outside the
# repository, and downloads again only when a checksum differs.
source "$(dirname "$0")/cluster-lib.sh"
[ "$(uname -sm)" = "Linux x86_64" ] || die "only Linux x86_64 checksums are recorded in cluster/versions.env"
downloads=$ROOT/.local/downloads
fetch "https://github.com/kubernetes-sigs/kind/releases/download/$KIND_VERSION/kind-linux-amd64" "$KIND_SHA256" "$BIN/kind" & a=$!
fetch "https://dl.k8s.io/release/$KUBECTL_VERSION/bin/linux/amd64/kubectl" "$KUBECTL_SHA256" "$BIN/kubectl" & b=$!
fetch "https://get.helm.sh/helm-$HELM_VERSION-linux-amd64.tar.gz" "$HELM_SHA256" "$downloads/helm.tar.gz" & c=$!
wait $a; wait $b; wait $c
tar -xzf "$downloads/helm.tar.gz" -C "$BIN" --strip-components=1 linux-amd64/helm
chmod +x "$BIN/kind" "$BIN/kubectl" "$BIN/helm"
