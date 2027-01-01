#!/usr/bin/env bash
# Fails if a chart contains a symbolic link.
#
# helm package follows symbolic links, so a link in a chart pulls whatever it
# points at into the package, including files outside the repository.
#
# Usage: scripts/check-chart-symlinks.sh [charts/<chart> ...]
# Without arguments, all charts are checked.
set -euo pipefail

SRCROOT="$(cd "$(dirname "$0")/.." && pwd)"

cd "${SRCROOT}"

if [[ $# -eq 0 ]]; then
  set -- charts
fi

links=$(find "$@" -type l)
if [[ -n "${links}" ]]; then
  while IFS= read -r link; do
    echo "::error file=${link}::${link} is a symbolic link. Charts must not contain symbolic links."
  done <<< "${links}"
  exit 1
fi

echo "No symbolic links in $*."
