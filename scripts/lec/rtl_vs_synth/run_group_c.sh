#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"

TAG="${1:?Usage: run_group_c.sh RUN_TAG}"

JOBS="${JOBS:-4}"

TOOLS="$ROOT/scripts/lec/rtl_vs_synth"

OUT="$ROOT/results/lec/$TAG/rtl_vs_synth"

mkdir -p "$OUT/tmp"

export TMPDIR="$OUT/tmp"

for STAGE in \
    05_abc_fast \
    06_before_dfflibmap \
    07_dfflibmap \
    08_final_mapped \
    09_synthesis_endpoint
do

    D="$OUT/$STAGE"
    COMB="$D/state_cut"

    echo "===== STARTING $STAGE ====="

    python3 "$TOOLS/state_cut.py" "$D" \
        | tee "$D/state_cut_preparation.log"

    SETUP="$COMB/eqy_work"
    PROOF="$COMB/eqy_work_proof"

    eqy -m \
        -d "$SETUP" \
        "$COMB/state_cut.eqy" \
        > "$COMB/setup.log" 2>&1

    python3 "$TOOLS/audit_state_cut.py" \
        "$COMB" "$SETUP" \
        | tee "$COMB/interface_audit.log"

    P="$(awk '{print $2}' "$SETUP/partition.list")"

    echo "===== EXECUTING STATE-CUT SAT PROOF ====="

    if ! eqy -j "$JOBS" \
        -d "$PROOF" \
        "$COMB/state_cut.eqy" \
        > "$COMB/proof.log" 2>&1
    then
        tail -n 40 "$COMB/proof.log"
        exit 1
    fi

    tail -n 5 "$COMB/proof.log"

    python3 "$TOOLS/audit_partitions.py" \
        "$PROOF"

    for F in \
        partition.list \
        matched.ids \
        "partitions/$P.sv" \
        "partitions/$P.il"
    do

        cmp "$SETUP/$F" "$PROOF/$F"

        echo "IDENTICAL: $F"

    done

    echo "===== PASSED: $STAGE ====="

done

echo "===== GROUP C LEC PASSED ====="
