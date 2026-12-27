#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

cd "$ROOT"

TAG="${1:?Usage: ./run_flow.sh RUN_TAG}"

if [[ ! "$TAG" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]*$ ]]; then

    echo "ERROR: Invalid run tag"
    exit 1

fi

SYNTH_TAG="${TAG}_synth"

export JOBS="${JOBS:-4}"
export LEC_JOBS="${LEC_JOBS:-$JOBS}"

unset VERILATOR_ROOT

for DIR in \
    "$ROOT/openlane/risc23_soc/runs/$TAG" \
    "$ROOT/openlane/risc23_soc/runs/$SYNTH_TAG" \
    "$ROOT/openlane/risc23_soc/runs/${TAG}_signoff" \
    "$ROOT/results/functional/$TAG" \
    "$ROOT/results/eco/$TAG" \
    "$ROOT/results/lec/$TAG" \
    "$ROOT/results/lec/$SYNTH_TAG"
do

    if [[ -e "$DIR" ]]; then

        echo "ERROR: Existing run data: $DIR"
        exit 1

    fi

done

mkdir -p "$ROOT/results/logs"

LOG="$ROOT/results/logs/${TAG}_complete_flow.log"

if [[ -e "$LOG" ]]; then

    echo "ERROR: Flow log already exists: $LOG"
    exit 1

fi

(
    set -euo pipefail

    START="$(date +%s)"

    echo "========================================"
    echo "IITB RISC23 GOLDEN RTL-TO-GDSII FLOW"
    echo "Run tag: $TAG"
    echo "Started: $(date)"
    echo "========================================"

    ./scripts/00_check_environment.sh

    ./scripts/01_functional_regression.sh "$TAG"

    echo "===== PRE-PD SYNTHESIS AND FORMAL VERIFICATION ====="

    ./scripts/02_synthesis.sh "$SYNTH_TAG"

    ./scripts/12_generate_checkpoints.sh "$SYNTH_TAG"

    ./scripts/13_rtl_vs_synth_lec.sh "$SYNTH_TAG"

    echo "===== VERIFIED PHYSICAL IMPLEMENTATION ====="

    VERIFIED_SYNTH_TAG="$SYNTH_TAG" \
        ./scripts/03_physical_design.sh "$TAG"

    ./scripts/05_antenna_repair.sh "$TAG"

    ./scripts/06_finalize_eco.sh "$TAG"

    ./scripts/07_convert_legacy.sh "$TAG"

    echo "===== PRE-SIGNOFF FORMAL VERIFICATION ====="

    ./scripts/11_synth_vs_final_lec.sh "$TAG"

    echo "===== PHYSICAL SIGNOFF ====="

    ./scripts/08_signoff.sh "$TAG"

    ./scripts/09_check_pdn.sh "$TAG"

    ./scripts/10_hierarchical_drc.sh "$TAG"

    python3 scripts/14_final_audit.py "$TAG" "$SYNTH_TAG"

    END="$(date +%s)"

    echo "========================================"
    echo "GOLDEN FLOW COMPLETED SUCCESSFULLY"
    echo "Finished: $(date)"
    echo "Runtime: $((END - START)) seconds"
    echo "========================================"

) 2>&1 | tee "$LOG"
