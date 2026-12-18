#!/usr/bin/env bash
# Times NepalKitCore's conversions, panchang and tithi dates in an optimized
# build, for comparing a change against main. Not a gate: timings vary by Mac.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../NepalKitCore"
NEPALKIT_BENCHMARK=1 swift test -c release --filter Benchmarks 2>&1 | grep -E "BENCH|error:" | sed 's/^.*BENCH /  /'
