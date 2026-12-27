#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TAG="${1:?Usage: 13_rtl_vs_synth_lec.sh RUN_TAG}"

TOOLS="$ROOT/scripts/lec/rtl_vs_synth"
OUT="$ROOT/results/lec/$TAG/rtl_vs_synth"

echo "===== RTL-TO-SYNTHESIS LEC ====="

"$TOOLS/run_group_a.sh" "$TAG"
"$TOOLS/run_group_b.sh" "$TAG"
"$TOOLS/prepare_group_c.sh" "$TAG"
"$TOOLS/run_group_c.sh" "$TAG"

python3 "$TOOLS/audit_chain.py" "$OUT"

echo "===== RTL-TO-SYNTHESIS LEC PASSED ====="
