#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

TAG="${1:?Usage: 01_functional_regression.sh RUN_TAG}"

OUT="$ROOT/results/functional/$TAG"

echo "===== FUNCTIONAL REGRESSION ====="

"$ROOT/scripts/functional/run_dual_sram.sh" "$TAG"

"$ROOT/scripts/functional/run_integration.sh" "$TAG"

python3 - "$OUT" <<'PY'
import sys
from pathlib import Path

root = Path(sys.argv[1])

results = {}

for suite, expected in [
    ("dual_sram", 8),
    ("integration", 6)
]:

    rows = (
        root / suite / "summary.tsv"
    ).read_text().splitlines()[1:]

    assert len(rows) == expected

    for row in rows:

        test, status = row.split("\t")

        assert test not in results
        assert status == "PASS", test

        results[test] = status

assert len(results) == 14

report = ["test\tstatus"]

report += [
    f"{test}\t{status}"
    for test, status in sorted(results.items())
]

(root / "verification_summary.tsv").write_text(
    "\n".join(report) + "\n"
)

print("Total tests:", len(results))
print("Passed:", len(results))
print("Failed: 0")
PY

echo "===== ALL 14 FUNCTIONAL TESTS PASSED ====="
