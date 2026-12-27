#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

: "${PDK_ROOT:?Please set PDK_ROOT}"

TAG="${1:?Usage: 11_synth_vs_final_lec.sh RUN_TAG}"

JOBS="${LEC_JOBS:-4}"

LIB="$PDK_ROOT/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"

SYNTH="$ROOT/openlane/risc23_soc/runs/$TAG/results/synthesis/risc23_soc.v"

FINAL="$ROOT/openlane/risc23_soc/runs/${TAG}_signoff/results/routing/risc23_soc.nl.v"

ECO="$ROOT/results/eco/$TAG/risc23_soc.eco.nl.v"

OUTPUT="$ROOT/results/lec/$TAG/synth_vs_final"

echo "===== FORMAL TOOL VERSIONS ====="

yosys -V
eqy --version
sby --version

test -s "$LIB"
test -s "$SYNTH"
test -s "$ECO"

if [[ ! -d "$ROOT/openlane/risc23_soc/runs/${TAG}_signoff" ]]; then

    FINAL="$ECO"

    echo "Verifying finalized ECO netlist before physical signoff"

fi

test -s "$FINAL"

cmp -s "$FINAL" "$ECO" || {
    echo "ERROR: Final netlist endpoint continuity failed"
    exit 1
}

if [[ -e "$OUTPUT" ]]; then
    echo "ERROR: LEC output directory already exists: $OUTPUT"
    exit 1
fi

mkdir -p "$OUTPUT/tmp"

export TMPDIR="$OUTPUT/tmp"

sha256sum "$SYNTH" "$FINAL" "$LIB" \
    > "$OUTPUT/input_checksums.txt"

echo "===== ELABORATING SYNTHESIS NETLIST ====="

yosys -Q -T -p "
    read_verilog \"$SYNTH\"
    write_json \"$OUTPUT/synth.json\"
" > "$OUTPUT/synth_yosys.log" 2>&1

echo "===== ELABORATING FINAL NETLIST ====="

yosys -Q -T -p "
    read_verilog \"$FINAL\"
    write_json \"$OUTPUT/final.json\"
" > "$OUTPUT/final_yosys.log" 2>&1

echo "===== PREPARING FORMAL MODELS ====="

python3 "$ROOT/scripts/lec/prepare_synth_final.py" \
    "$OUTPUT" \
    "$OUTPUT/final.json" \
    2>&1 | tee "$OUTPUT/preparation.log"

echo "===== GENERATING EQY CONFIGURATION ====="

cat > "$OUTPUT/synth_vs_final.eqy" <<EQY
[gold]
read_liberty -ignore_miss_func -ignore_miss_dir -ignore_miss_data_latch "$LIB"
read_json "$OUTPUT/gold_formal.json"
hierarchy -simcheck -top risc23_soc
prep -top risc23_soc -flatten

[gate]
read_liberty -ignore_miss_func -ignore_miss_dir -ignore_miss_data_latch "$LIB"
read_json "$OUTPUT/gate_formal.json"
hierarchy -simcheck -top risc23_soc
prep -top risc23_soc -flatten

[strategy simple]
use sat
depth 10
EQY

echo "===== STARTING SYNTHESIS-TO-FINAL LEC ====="

eqy -j "$JOBS" \
    -d "$OUTPUT/eqy_work" \
    "$OUTPUT/synth_vs_final.eqy" \
    2>&1 | tee "$OUTPUT/proof.log"

grep -Fq "DONE (PASS, rc=0)" "$OUTPUT/proof.log"

echo "===== PARTITION STATUS SUMMARY ====="

find "$OUTPUT/eqy_work/strategies" \
    -mindepth 3 -maxdepth 3 -name status \
    -exec awk 'FNR==1 {print $1}' {} + \
    | sort | uniq -c

echo "===== SYNTHESIS-TO-FINAL LEC PASSED ====="

