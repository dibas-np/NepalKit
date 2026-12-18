#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../NepalKitCore"
NEPALKIT_BENCHMARK=1 swift test -c release --filter Benchmarks 2>&1 | grep -E "BENCH|error:" | sed 's/^.*BENCH /  /'
