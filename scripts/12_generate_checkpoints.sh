#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

: "${PDK_ROOT:?Please set PDK_ROOT}"

IMAGE="efabless/openlane@sha256:735dcc4c1fe41a44d81b1477f79e480914ada7c201e42716f181e9fa26c5292b"

TAG="${1:?Usage: 12_generate_checkpoints.sh RUN_TAG}"

INPUT="$ROOT/openlane/risc23_soc/runs/$TAG"
SRC="$ROOT/scripts/lec/synthesis_checkpoints"

OUTPUT="$ROOT/results/lec/$TAG/synthesis_checkpoints"

for F in \
    config.tcl \
    tmp/synthesis/trimmed.lib \
    tmp/synthesis/1-trimmed.no_pg.lib \
    tmp/synthesis/1-sky130_fd_sc_hd__tt_025C_1v80.no_pg.lib \
    results/synthesis/risc23_soc.v
do
    test -s "$INPUT/$F"
done

if [[ -e "$OUTPUT" ]]; then
    echo "ERROR: Checkpoint output already exists: $OUTPUT"
    exit 1
fi

mkdir -p "$OUTPUT/stages" "$OUTPUT/replays"

STAGES=(
    01_before_fsm
    02_after_fsm
    02b_before_techmap
    03_after_techmap
    04_after_abc_fast
    05_before_dfflibmap
    06_after_dfflibmap
    07_final_mapped
)

for STAGE in "${STAGES[@]}"; do

    echo "===== GENERATING $STAGE ====="

    WORK="$OUTPUT/replays/$STAGE"

    mkdir -p "$WORK"/{tmp,results,reports,stages}

    python3 "$SRC/generate.py" \
        "$STAGE" \
        "$WORK/synth_staged.tcl"

    cp "$SRC/replay.tcl" "$WORK/replay.tcl"

    docker run --rm \
        -v "$ROOT:/work:ro" \
        -v "$PDK_ROOT:/pdks:ro" \
        -v "$WORK:/replay" \
        -e PDK_ROOT=/pdks \
        -e "GOLDEN_RUN_TAG=$TAG" \
        -w /openlane \
        --entrypoint bash \
        "$IMAGE" \
        -c 'yosys -c /replay/replay.tcl' \
        2>&1 | tee "$WORK/replay.log"

    test -s "$WORK/stages/$STAGE.il"

    cp "$WORK/stages/$STAGE.il" \
       "$OUTPUT/stages/$STAGE.il"

    echo "===== CHECKPOINT GENERATED: $STAGE ====="

done

REPLAY="$OUTPUT/replays/07_final_mapped/results/risc23_soc.v"
ORIGINAL="$INPUT/results/synthesis/risc23_soc.v"

test -s "$REPLAY"

echo "===== SYNTHESIS ENDPOINT VALIDATION ====="

sha256sum "$ORIGINAL" "$REPLAY"

if ! cmp -s "$ORIGINAL" "$REPLAY"; then
    echo "ERROR: Replay synthesis endpoint differs"
    exit 1
fi

echo "PASS: Exact synthesis endpoint reproduced"

echo "===== CHECKPOINT GENERATION COMPLETED ====="

ls -lh "$OUTPUT/stages"

