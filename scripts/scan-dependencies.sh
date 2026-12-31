#!/usr/bin/env bash
# Fails on high or critical advisories. Usage: scan-dependencies.sh [folder]
source "$(dirname "$0")/lib.sh"
target=$(existing "${1:-$ROOT/app}")
[ -f "$target/package-lock.json" ] || die "no package-lock.json in $target"
cd "$target"
npm audit --audit-level=high
