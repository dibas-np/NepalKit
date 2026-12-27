#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 Dibas Sigdel
# Installs the packed npm and Python packages in a temporary folder, runs their
# README examples, and checks that both give the same results on every day.
# Needs Node 22.12 or later and Python 3.9 or later. Usage: ports/check/check.sh
set -euo pipefail

export PIP_DISABLE_PIP_VERSION_CHECK=1
ports="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

(cd "$ports/npm" && npm pack --silent --pack-destination "$work" >/dev/null)
npm install --silent --no-save --prefix "$work" "$work"/nepalkit-*.tgz
cp "$ports/check/check.mjs" "$work"

python3 -m venv "$work/venv"
"$work/venv/bin/pip" wheel --quiet --only-binary :all: --no-deps --wheel-dir "$work" "$ports/python"
"$work/venv/bin/pip" install --quiet --no-index "$work"/nepalkit-*.whl

node "$work/check.mjs" >"$work/npm.txt"
PYTHONUTF8=1 "$work/venv/bin/python" -I "$ports/check/check.py" >"$work/python.txt"
diff "$work/npm.txt" "$work/python.txt" | head -20
echo "npm and Python agree on $(wc -l <"$work/npm.txt" | tr -d ' ') lines of results"
