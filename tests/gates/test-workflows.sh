#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
scan=$SCRIPTS/scan-workflows.sh
accepts "this repository's workflows" "$scan"

mkdir -p "$WORK/bad/.github/workflows" "$WORK/skipped/.github/workflows"
cp "$GATES/workflows/bad/workflow.yml" "$WORK/bad/.github/workflows/"
for rule in dangerous-triggers template-injection unpinned-uses; do
  blocks "workflow with $rule" 14 "$rule" "$scan" "$WORK/bad"
done

cp "$ROOT/.github/workflows/security.yml" "$WORK/skipped/.github/workflows/"
cp "$ROOT/.github/workflows/security.yml" "$WORK/skipped/.github/workflows/unread.txt"
blocks "workflow file that zizmor skipped" 2 "did not audit unread.txt" "$scan" "$WORK/skipped"
