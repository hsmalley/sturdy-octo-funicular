#!/usr/bin/env bash

set -euo pipefail

status=0

for file in "$@"; do
    [[ -f "${file}" ]] || continue
    if ! file_status="$(sops filestatus "${file}" 2>&1)"; then
        echo "error: cannot read ${file}: ${file_status}" >&2
        status=1
    elif ! jq -e '.encrypted == true' <<<"${file_status}" >/dev/null 2>&1; then
        echo "error: ${file} is not encrypted with SOPS" >&2
        status=1
    fi
done

exit "${status}"
