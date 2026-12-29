#!/usr/bin/env bash
set -euo pipefail

# MAS archives pass a reserved BUILD_NUMBER instead of modifying the checkout.
if [[ "${AMERICANO_MANAGED_BUILD:-}" == YES ]]; then
    if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then exit 0; fi
    return 0
fi

if [[ -n "${SRCROOT:-}" && -n "${PRODUCT_NAME:-}" ]]; then
    cd "${SRCROOT}/${PRODUCT_NAME}/Resources" || exit 1
else
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    cd "${SCRIPT_DIR}/../Americano/Resources" || exit 1
fi

FILE_NAME="Config.xcconfig"

increase_build_number() {
    local previous_build
    previous_build="$(awk -F "=" '/BUILD_NUMBER/ {print $2}' "${FILE_NAME}" | tr -d ' ')"

    local state="$HOME/Library/Developer/Americano/mas-build-number"
    local reserve=false last today new_build
    if [[ "${BASH_SOURCE[0]}" == "$0" && "${1:-}" == --reserve-mas ]]; then
        reserve=true
        if [[ -f "$state" ]]; then
            last=$(cat "$state")
            [[ "$last" =~ ^[0-9]{11}$ ]] || { echo "Invalid MAS build counter" >&2; return 1; }
            if (( last > previous_build )); then previous_build=$last; fi
        fi
    fi

    today=$(date +%Y%m%d)
    if [[ "${previous_build:0:8}" == "$today" ]]; then
        new_build=$((previous_build + 1))
    elif [[ "${previous_build:0:8}" < "$today" ]]; then
        new_build="${today}001"
    else
        echo "Build counter is ahead of the local date" >&2
        return 1
    fi

    if $reserve; then
        mkdir -p "$(dirname "$state")"
        echo "$new_build" > "$state"
        echo "$new_build"
        return
    fi

    sed -i -e "/BUILD_NUMBER =/ s/= .*/= ${new_build}/" "${FILE_NAME}"
    rm -f "${FILE_NAME}-e"

    echo "Bumped Build Number: ${new_build}"
}

increase_build_number "$@"
