#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
# Copied out of the repository so that the normal scan's exclusions do not apply.
cp -r "$GATES/semgrep/bad" "$GATES/semgrep/good" "$WORK/"
mkdir "$WORK/own" "$WORK/public"
mv "$WORK/bad/node-http.ts" "$WORK/own/"
mv "$WORK/bad/express-sequelize.js" "$WORK/public/"

accepts "query with a bound parameter" "$SCRIPTS/scan-code.sh" "$WORK/good" &
good=$!
# Separate output files, because these run at the same time.
(WORK=$WORK/own; blocks "SQL injection through node:http (our rule)" 1 "http-query-value-in-sql" "$SCRIPTS/scan-code.sh" "$WORK") &
own=$!
(WORK=$WORK/public; blocks "SQL injection through Express (public rules)" 1 "sequelize-injection" "$SCRIPTS/scan-code.sh" "$WORK") &
public=$!
status=0
wait $good || status=1; wait $own || status=1; wait $public || status=1
exit $status
