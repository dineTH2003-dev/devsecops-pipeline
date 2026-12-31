#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
accepts "the service's own lockfile" "$SCRIPTS/scan-dependencies.sh"

# Built here, not committed, so that Dependabot does not raise alerts for it.
mkdir "$WORK/bad"
echo '{"name":"bad","version":"1.0.0","private":true,"dependencies":{"lodash":"4.17.20"}}' >"$WORK/bad/package.json"
(cd "$WORK/bad" && npm install --package-lock-only --ignore-scripts --no-audit --no-fund >/dev/null)
blocks "lodash with a known high severity flaw" 1 "Severity: (high|critical)" "$SCRIPTS/scan-dependencies.sh" "$WORK/bad"
