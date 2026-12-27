#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"

cd "$ROOT"

TAG="${1:?Usage: run_group_b.sh RUN_TAG}"
JOBS="${JOBS:-4}"

TOOLS="$ROOT/scripts/lec/rtl_vs_synth"

STAGES="$ROOT/results/lec/$TAG/synthesis_checkpoints/stages"

OUT="$ROOT/results/lec/$TAG/rtl_vs_synth"

PREVIOUS="$OUT/02_fsm"

C="$OUT/03_pretechmap"
D="$OUT/04_techmap"

test -s "$PREVIOUS/post_fsm.json"
test -s "$PREVIOUS/gate_formal.json"

test -s "$STAGES/02b_before_techmap.il"
test -s "$STAGES/03_after_techmap.il"

if [[ -e "$C" || -e "$D" ]]; then
    echo "ERROR: Group B directories already exist"
    exit 1
fi

echo "===== VERIFYING GROUP A STATUS ====="

python3 "$TOOLS/audit_partitions.py" \
    "$PREVIOUS/eqy_work"

mkdir -p "$C" "$D" "$OUT/tmp"

export TMPDIR="$OUT/tmp"

echo "===== PREPARING PRE-TECHMAP CHECKPOINT ====="

cp "$PREVIOUS/post_fsm.json" "$C/rtl.json"

yosys -Q -T -p "
    read_rtlil $STAGES/02b_before_techmap.il
    hierarchy -check -top risc23_soc
    proc
    flatten
    opt
    memory
    opt
    write_json $C/pretechmap.json
" > "$C/elaboration.log" 2>&1

python3 "$TOOLS/prepare_formal.py" \
    "$C" "$C/pretechmap.json" \
    | tee "$C/preparation.log"

cmp "$PREVIOUS/gate_formal.json" "$C/gold_formal.json"

echo "PASS: Checkpoint 02 -> 03 continuity"

echo "===== PREPARING POST-TECHMAP CHECKPOINT ====="

cp "$C/pretechmap.json" "$D/rtl.json"

yosys -Q -T -p "
    read_rtlil $STAGES/03_after_techmap.il
    hierarchy -check -top risc23_soc
    proc
    flatten
    opt
    memory
    opt
    write_json $D/post_techmap.json
" > "$D/elaboration.log" 2>&1

python3 "$TOOLS/prepare_formal.py" \
    "$D" "$D/post_techmap.json" \
    | tee "$D/preparation.log"

cmp "$C/gate_formal.json" "$D/gold_formal.json"

echo "PASS: Checkpoint 03 -> 04 continuity"

echo "===== GENERATING EQY CONFIGURATIONS ====="

for WORK in "$C" "$D"; do

    NAME="$(basename "$WORK")"

    python3 - "$TOOLS/templates/$NAME.eqy" "$WORK" <<'PY'
import sys
from pathlib import Path

template = Path(sys.argv[1])
work = Path(sys.argv[2])

text = template.read_text()

assert text.count("@GOLD@") == 1
assert text.count("@GATE@") == 1

text = text.replace(
    "@GOLD@", str(work / "gold_formal.json")
)

text = text.replace(
    "@GATE@", str(work / "gate_formal.json")
)

(work / "proof.eqy").write_text(text)

PY

done

for WORK in "$C" "$D"; do

    NAME="$(basename "$WORK")"

    echo "===== SETTING UP $NAME ====="

    eqy -m \
        -d "$WORK/eqy_work" \
        "$WORK/proof.eqy" \
        > "$WORK/setup.log" 2>&1

    tail -n 5 "$WORK/setup.log"

    echo "Generated partitions:"
    wc -l "$WORK/eqy_work/partition.list"

    python3 "$TOOLS/patch_pdr.py" \
        "$WORK/eqy_work" \
        | tee "$WORK/pdr_patch.log"

    echo "===== EXECUTING SAT AND PDR: $NAME ====="

    if ! make \
        -C "$WORK/eqy_work" \
        -f strategies.mk \
        -j "$JOBS" -k all \
        > "$WORK/proof.log" 2>&1
    then
        tail -n 30 "$WORK/proof.log"
        echo "ERROR: Strategy execution failed"
        exit 1
    fi

    tail -n 10 "$WORK/proof.log"

    python3 "$TOOLS/audit_partitions.py" \
        "$WORK/eqy_work" \
        | tee "$WORK/partition_audit.log"

done

echo "===== GROUP B LEC PASSED ====="
