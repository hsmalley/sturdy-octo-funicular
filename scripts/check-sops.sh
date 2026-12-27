#!/usr/bin/env bash

set -euo pipefail

status=0

# Read the staged blob rather than the working tree: a secret staged before it
# was encrypted must not pass the hook just because the worktree copy is
# encrypted, and a file deleted from the worktree must not pass either.
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "error: not inside a Git work tree, cannot verify staged contents" >&2
    exit 1
fi

staged="$(mktemp -d)"
trap 'rm -rf "${staged}"' EXIT

for file in "$@"; do
    if ! mkdir -p "${staged}/$(dirname "${file}")" 2>/dev/null; then
        continue
    fi
    if ! git show ":${file}" > "${staged}/${file}" 2>/dev/null; then
        # Nothing staged under this path, so nothing of it is being committed.
        continue
    fi

    target="${staged}/${file}"
    if ! file_status="$(sops filestatus "${target}" 2>&1)"; then
        echo "error: ${file}: ${file_status}" >&2
        status=1
    elif ! jq -e '.encrypted == true' <<<"${file_status}" >/dev/null 2>&1; then
        echo "error: ${file} is not encrypted with SOPS" >&2
        status=1
    fi
done

exit "${status}"
