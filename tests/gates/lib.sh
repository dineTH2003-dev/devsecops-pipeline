# Helpers for gate tests. A test passes only when the gate blocks the bad input
# for the expected reason and accepts the good input.
# shellcheck shell=bash
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
SCRIPTS=$ROOT/scripts
GATES=$ROOT/tests/gates
# Inside the repository because Docker Desktop does not share /tmp. Ignored by Git.
mkdir -p "$ROOT/.local/tmp"
WORK=$(mktemp -d "$ROOT/.local/tmp/gate-test.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
# Clean up when interrupted too: bash skips the EXIT trap for these signals.
trap 'exit 130' INT TERM

fail() { echo "FAIL  $1"; sed 's/^/      /' "$WORK/out" | tail -40; exit 1; }

# blocks <name> <exit code> <text that must appear> <command...>
# The exact exit code separates "found a problem" from "the scanner crashed".
blocks() {
  local name=$1 want=$2 reason=$3 code=0; shift 3
  "$@" >"$WORK/out" 2>&1 || code=$?
  [ "$code" -ne 0 ] || fail "$name: was accepted"
  [ "$code" -eq "$want" ] || fail "$name: exit code $code, expected $want"
  grep -qE -- "$reason" "$WORK/out" || fail "$name: blocked, but not for the expected reason ($reason)"
  echo "ok    blocked:  $name"
}

# accepts <name> <command...>
accepts() {
  local name=$1; shift
  "$@" >"$WORK/out" 2>&1 || fail "$name: was blocked"
  echo "ok    accepted: $name"
}
