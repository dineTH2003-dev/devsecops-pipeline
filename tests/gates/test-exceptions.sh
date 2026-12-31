#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
check=$SCRIPTS/check-exceptions.sh
soon=$(date -u -d '+30 days' +%F)
write() { # write <reason> <owner> <expires>
  jq -n --arg r "$1" --arg o "$2" --arg e "$3" \
    '[{id: "CVE-2026-12345", reason: $r, owner: $o, expires: $e}]' >"$WORK/risks.json"
}
reason="The vulnerable function is never called."
run() { "$check" "$WORK/risks.json" "$WORK/ignore.yaml"; }

accepts "this repository's accepted risks" "$check"
write "$reason" someone "$soon"; accepts "complete exception" run
write "$reason" someone "$(date -u +%F)"; accepts "exception on its last day" run
write "$reason" someone "$(date -u -d yesterday +%F)"; blocks "expired exception" 1 "expired on" run
write "" someone "$soon"; blocks "exception without a reason" 1 "needs a reason" run
write "$reason" " " "$soon"; blocks "exception without an owner" 1 "needs an owner" run
write "$reason" someone "$(date -u -d '+1 year' +%F)"; blocks "exception valid for a year" 1 "more than 90 days" run
write "$reason" someone never; blocks "exception without a date" 1 "must be a date" run
echo '{' >"$WORK/risks.json"; blocks "unreadable exceptions file" 2 "must hold a JSON list" run
