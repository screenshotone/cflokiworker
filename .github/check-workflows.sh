#!/usr/bin/env bash
# The first step of every deploy and release workflow: fails when a workflow of
# this repository breaks one of two rules (ScreenshotOne's security notes,
# 2026-12-01):
#
# - No workflow runs on pull_request_target, workflow_run or issue_comment.
#   Those run in the context of the main branch, with its cache and its
#   secrets, on code or text that comes from outside, so they could poison
#   what a deploy restores from the cache or read the deploy's secrets.
# - Every action is pinned to a full commit SHA. A tag can be moved to other
#   code, which would then run next to the deploy's secrets. The pins are
#   updated by hand.
#
#   bash .github/check-workflows.sh
#
# Commented-out lines do not count.
set -euo pipefail

cd "$(dirname "$0")/workflows"
shopt -s nullglob
files=(*.yml *.yaml)
failed=0

triggers=$(grep -HnE '^[^#]*\b(pull_request_target|workflow_run|issue_comment)\b' "${files[@]}" || true)
if [ -n "$triggers" ]; then
    echo "These workflows run on a trigger that is not allowed here:"
    echo "$triggers"
    failed=1
fi

# local actions (./) and Docker images pinned by digest are fine
unpinned=$(grep -HnE '^[^#]*uses:' "${files[@]}" \
    | grep -vE "uses:[[:space:]]*[\"']?(\./|docker://[^ ]+@sha256:[0-9a-f]{64}|[^@ ]+@[0-9a-f]{40}([\"'[:space:]]|$))" || true)
if [ -n "$unpinned" ]; then
    echo "These actions are not pinned to a full commit SHA:"
    echo "$unpinned"
    failed=1
fi

exit "$failed"
