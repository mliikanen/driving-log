#!/usr/bin/env bash
# Fails when a change is still under openspec/changes/ and not in its archive/. What is merged must be archived, so that
# main's specs describe what is built (docs/change-workflow.md).
#
# Usage: scripts/ci/change-archived.sh [<project root>]    (default: this repository)
set -euo pipefail
cd "${1:-$(dirname "$0")/../..}"

open="$(find openspec/changes -mindepth 1 -maxdepth 1 -type d ! -name archive -printf '%f\n' | sort)"
if [ -n "$open" ]; then
  echo "Not archived yet: $(tr '\n' ' ' <<< "$open")"
  echo "Archive as the last commit before merging."
  exit 1
fi
echo "Every change is archived."
