#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"

cd "$ROOT"

TAG="${1:?Usage: run_group_a.sh RUN_TAG}"
JOBS="${JOBS:-4}"

TOOLS="$ROOT/scripts/lec/rtl_vs_synth"

STAGES="$ROOT/results/lec/$TAG/synthesis_checkpoints/stages"

OUT="$ROOT/results/lec/$TAG/rtl_vs_synth"

A="$OUT/01_rtl_vs_prefsm"
B="$OUT/02_fsm"

test -s "$STAGES/01_before_fsm.il"
test -s "$STAGES/02_after_fsm.il"

command -v yosys
command -v eqy

yosys -V
eqy --version

if [[ -e "$A" || -e "$B" ]]; then
    echo "ERROR: Group A verification directories already exist"
    exit 1
fi

mkdir -p "$A" "$B" "$OUT/tmp"

export TMPDIR="$OUT/tmp"

mapfile -t RTL_FILES < "$TOOLS/rtl_files.txt"

for F in "${RTL_FILES[@]}"; do
    test -s "$F"
done

echo "===== ELABORATING ORIGINAL RTL ====="

yosys -Q -T -p "
    read_verilog -sv -lib config/sram_blackbox.v
    read_verilog -sv ${RTL_FILES[*]}
    hierarchy -check -top risc23_soc
    proc
    flatten
    opt
    memory
    opt
    write_json $A/rtl.json
" > "$A/rtl_elaboration.log" 2>&1

echo "===== ELABORATING PRE-FSM CHECKPOINT ====="

yosys -Q -T -p "
    read_rtlil $STAGES/01_before_fsm.il
    hierarchy -check -top risc23_soc
    proc
    flatten
    opt
    memory
    opt
    write_json $B/rtl.json
" > "$B/before_fsm.log" 2>&1

echo "===== ELABORATING POST-FSM CHECKPOINT ====="

yosys -Q -T -p "
    read_rtlil $STAGES/02_after_fsm.il
    hierarchy -check -top risc23_soc
    proc
    flatten
    opt
    memory
    opt
    write_json $B/post_fsm.json
" > "$B/after_fsm.log" 2>&1

echo "===== PREPARING FORMAL MODELS ====="

python3 "$TOOLS/prepare_formal.py" \
    "$A" "$B/rtl.json" \
    | tee "$A/preparation.log"

python3 "$TOOLS/prepare_formal.py" \
    "$B" "$B/post_fsm.json" \
    | tee "$B/preparation.log"

cmp "$A/gate_formal.json" "$B/gold_formal.json"

echo "PASS: Checkpoint 01 -> 02 continuity"

echo "===== NORMALIZING RTL ENDPOINT ====="

python3 "$TOOLS/normalize_top.py" \
    "$A/gold_formal.json" "$A/gold_top.json"

python3 "$TOOLS/normalize_top.py" \
    "$A/gate_formal.json" "$A/gate_top.json"

cat > "$A/proof.eqy" <<EOF
[gold]
read_json $A/gold_top.json
hierarchy -simcheck -top risc23_soc
prep -top risc23_soc -flatten

[gate]
read_json $A/gate_top.json
hierarchy -simcheck -top risc23_soc
prep -top risc23_soc -flatten

[strategy simple]
use sat
depth 5
EOF

cat > "$B/proof.eqy" <<EOF
[gold]
read_json $B/gold_formal.json
hierarchy -simcheck -top risc23_soc
prep -top risc23_soc -flatten

[gate]
read_json $B/gate_formal.json
hierarchy -simcheck -top risc23_soc
prep -top risc23_soc -flatten

[match risc23_soc]
gold-nomatch /^u_subsystem\.u_core\.(u_idrf\.(imm_sel_out|srcA_sel_out|srcB_sel_out)|id_rf_(imm_sel|srcA_sel|srcB_sel)|u_rf_stage\.(imm_sel_in|srcA_sel_in|srcB_sel_in))(\[[0-9]+\])?$/

[strategy simple]
use sat
depth 5
EOF

for D in "$A" "$B"; do

    echo "===== PROVING $(basename "$D") ====="

    if ! eqy -j "$JOBS" \
        -d "$D/eqy_work" \
        "$D/proof.eqy" \
        > "$D/proof.log" 2>&1
    then
        tail -n 40 "$D/proof.log"
        echo "ERROR: Equivalence proof failed"
        exit 1
    fi

    tail -n 5 "$D/proof.log"

    python3 "$TOOLS/audit_partitions.py" \
        "$D/eqy_work" \
        | tee "$D/partition_audit.log"

done

echo "===== GROUP A LEC PASSED ====="
