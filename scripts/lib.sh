# Shared by every scan script. Source it; do not run it.
# shellcheck shell=bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../tools.env
source "$ROOT/tools.env"

die() { echo "error: $*" >&2; exit 2; }

# Absolute path of an existing file or folder. Docker silently creates missing
# mount sources, which would turn a typo into a clean scan of an empty folder.
existing() { [ -e "$1" ] || die "no such path: $1"; realpath "$1"; }

# With SARIF_DIR set, scripts also write reports there for the GitHub Security tab.
# "sarif" holds the Docker options for that folder, mounted at /sarif.
sarif=()
if [ -n "${SARIF_DIR:-}" ]; then
  mkdir -p "$SARIF_DIR"
  sarif=(--volume "$(realpath "$SARIF_DIR"):/sarif")
fi

# Runs a scanner as the current user with no extra privileges.
# Usage: scanner <docker options> <image> <arguments>
scanner() {
  docker run --rm --user "$(id -u):$(id -g)" --cap-drop=ALL \
    --security-opt=no-new-privileges --env HOME=/tmp "$@"
}
