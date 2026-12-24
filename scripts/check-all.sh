#!/usr/bin/env bash

# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Dibas Sigdel

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

total="$(grep -c '^gate ' "${BASH_SOURCE[0]}")"
ran=0
summary=""
current=""

report() {
    local status=$?
    printf '\n==> summary\n'
    if [[ -n "$summary" ]]; then
        printf '%s' "$summary"
    fi
    if [[ "$status" -ne 0 ]]; then
        printf '  FAIL  %s\n' "$current"
        printf '\n==> FAILED at: %s\n' "$current"
    elif [[ -n "$current" || "$ran" -lt "$total" ]]; then
        printf '\n==> stopped at: %s, %d of %d gates run\n' "${current:-before the next gate}" "$ran" "$total"
        exit 1
    else
        printf '\n==> all %d gates passed\n' "$total"
    fi
}
trap report EXIT

gate() {
    local name="$1"
    shift
    current="$name"
    ran=$((ran + 1))
    printf '\n==> [%d/%d] %s\n' "$ran" "$total" "$name"
    "$@"
    summary="$summary$(printf '  pass  %s' "$name")"$'\n'
    current=""
}

derived="$repo_root/DerivedData"
gate "app and Xcode test targets build" bash -c '
    set -euo pipefail
    xcodebuild -project "$1/NepalKit.xcodeproj" -scheme NepalKit \
        -configuration Debug -derivedDataPath "$2" -onlyUsePackageVersionsFromResolvedFile \
        -destination "platform=macOS,arch=$(uname -m)" CODE_SIGNING_ALLOWED=NO build-for-testing
    plist="$2/Build/Products/Debug/NepalKit.app/Contents/Info.plist"
    if [[ ! -f "$plist" ]]; then
        echo "the build reported success but produced no Info.plist at $plist" >&2
        exit 1
    fi
    echo "NEPAKIT_BUILT_PLIST=$plist"
' _ "$repo_root" "$derived"
if [[ -f "$derived/Build/Products/Debug/NepalKit.app/Contents/Info.plist" ]]; then
    NEPAKIT_BUILT_PLIST="$derived/Build/Products/Debug/NepalKit.app/Contents/Info.plist"
    export NEPAKIT_BUILT_PLIST
fi

gate "SwiftLint" bash -c '
    set -euo pipefail
    python3 "$1/scripts/test_swiftlint.py"
    "$1/scripts/swiftlint.sh" lint --strict
' _ "$repo_root"
gate "core tests (NepalKitCore)" bash -c 'cd "$1" && swift test' _ "$repo_root/NepalKitCore"
gate "app-layer tests (scripts/apptests)" "$repo_root/scripts/run-app-tests.sh"
gate "dataset parser suite" python3 "$repo_root/scripts/test_dataset_parsers.py"
gate "exported calendar data" python3 "$repo_root/scripts/export-calendar-data.py" --check
gate "cask updater suite" python3 "$repo_root/scripts/test_update_cask.py"
gate "changelog suite" python3 "$repo_root/scripts/test_update_changelog.py"
gate "Patro reminder suite" python3 "$repo_root/scripts/test_check_patro_reminder.py"
gate "LaunchServices unregistration suite" python3 "$repo_root/scripts/test_unregister_launchservices.py"
gate "release product verifier suite" python3 "$repo_root/scripts/test_verify_release_product.py"
gate "coverage parser suite" python3 "$repo_root/scripts/test_measure_coverage.py"
gate "coverage floor" python3 "$repo_root/scripts/measure-coverage.py"
gate "deployment floor consistency" bash -c '
    set -euo pipefail
    python3 "$1/scripts/test_verify_deployment_floor.py"
    python3 "$1/scripts/verify-deployment-floor.py"
' _ "$repo_root"
gate "package release script suite" python3 "$repo_root/scripts/test_release_core.py"
gate "Watch support tests (NepalKitWatchSupport)" bash -c 'cd "$1" && swift test' _ "$repo_root/NepalKitWatchSupport"
gate "MCP helper tests (NepalKitMCP)" bash -c 'cd "$1" && swift test' _ "$repo_root/NepalKitMCP"
gate "store tests (NepalKitStore)" bash -c 'cd "$1" && swift test' _ "$repo_root/NepalKitStore"
gate "calendar tools tests (NepalKitTools)" bash -c 'cd "$1" && swift test' _ "$repo_root/NepalKitTools"
gate "Watch suite (watchOS Simulator)" xcodebuild test \
    -project "$repo_root/NepalKit.xcodeproj" \
    -scheme "NepalKitWatch Watch App" \
    -configuration Debug \
    -onlyUsePackageVersionsFromResolvedFile \
    -destination 'platform=watchOS Simulator,name=Apple Watch SE 3 (40mm),OS=27.0' \
    CODE_SIGNING_ALLOWED=NO
