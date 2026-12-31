#!/usr/bin/env bash
# Checks the accepted risks, then writes them as a Trivy ignore file.
# Usage: check-exceptions.sh [accepted-risks.json] [output]
source "$(dirname "$0")/lib.sh"
target=$(existing "${1:-$ROOT/exceptions/accepted-risks.json}")
output=${2:-$ROOT/.local/trivyignore.yaml}
today=$(date -u +%F)
latest=$(date -u -d '+90 days' +%F)
jq -e 'type == "array"' "$target" >/dev/null || die "$target must hold a JSON list"

problems=$(jq -r --arg today "$today" --arg latest "$latest" '
  def text: if type == "string" then gsub("^\\s+|\\s+$"; "") else "" end;
  (group_by(.id?)[] | select(length > 1) | "\(.[0].id): listed more than once"),
  (.[] | (.id? // "entry without an id") as $id |
    (if (.id? | text | test("^(CVE-[0-9]{4}-[0-9]{4,}|GHSA(-[a-z0-9]{4}){3})$")) then empty else "\($id): id must be a CVE or GHSA identifier" end),
    (if (.reason? | text | length) >= 20 then empty else "\($id): needs a reason of at least 20 characters" end),
    (if (.owner? | text | length) > 0 then empty else "\($id): needs an owner" end),
    (.expires? | text) as $expires |
    (if ($expires | test("^[0-9]{4}-[0-9]{2}-[0-9]{2}$") | not) then "\($id): expires must be a date such as 2027-01-31"
     elif $expires < $today then "\($id): expired on \($expires)"
     elif $expires > $latest then "\($id): expires more than 90 days from now"
     else empty end))' "$target")
if [ -n "$problems" ]; then echo "$problems"; exit 1; fi

mkdir -p "$(dirname "$output")"
# JSON is valid YAML, which is the format Trivy expects for this file.
jq '{vulnerabilities: map({id, statement: "\(.reason) (owner: \(.owner))"})}' "$target" >"$output"
echo "$(jq length "$target") accepted risk(s), all valid"
