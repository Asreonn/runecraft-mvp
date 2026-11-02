#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/../.."
mkdir -p tests/artifacts
export PYTHONDONTWRITEBYTECODE=1
python3 tests/python/test_crafting_v3.py 2>&1 | tee tests/artifacts/python-crafting-v3.log
python3 tests/python/test_mechanics.py | tee tests/artifacts/python-mechanics.log
python3 tests/python/test_mechanics_v3.py 2>&1 | tee tests/artifacts/python-mechanics-v3.log
python3 tests/python/test_field_events.py 2>&1 | tee tests/artifacts/python-field-events.log
python3 tests/python/test_monotone_v2.py | tee tests/artifacts/python-monotone.log
python3 tests/python/compiler_parity.py | tee tests/artifacts/python-parity.log
