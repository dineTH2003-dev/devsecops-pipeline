#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"

new_repo() {
  git init -q "$1"
  git -C "$1" config user.name test
  git -C "$1" config user.email test@example.invalid
  git -C "$1" config commit.gpgsign false
  echo "# demo" >"$1/README.md"
  git -C "$1" add . && git -C "$1" commit -qm "Add readme"
}
random() { LC_ALL=C tr -dc "$1" </dev/urandom | head -c "$2" || true; }

new_repo "$WORK/good"
accepts "repository without secrets" "$SCRIPTS/scan-secrets.sh" "$WORK/good"

# A random key in the AWS format, committed and then deleted: only a scan of the
# full history finds it. It is fake, so it is reported as unverified.
new_repo "$WORK/bad"
printf 'aws_access_key_id = AKIA%s\naws_secret_access_key = %s\n' \
  "$(random 'A-Z2-7' 16)" "$(random 'A-Za-z0-9' 40)" >"$WORK/bad/config"
git -C "$WORK/bad" add . && git -C "$WORK/bad" commit -qm "Add config"
git -C "$WORK/bad" rm -q config && git -C "$WORK/bad" commit -qm "Remove config"
export SECRET_RESULTS=verified,unknown,unverified
blocks "AWS key deleted in a later commit" 183 "Detector Type: AWS" "$SCRIPTS/scan-secrets.sh" "$WORK/bad"

git clone -q --depth 1 "file://$WORK/bad" "$WORK/shallow"
blocks "shallow clone that hides history" 2 "full history is required" "$SCRIPTS/scan-secrets.sh" "$WORK/shallow"
