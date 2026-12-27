#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"

cd "$ROOT"

TAG="${1:?Usage: prepare_group_c.sh RUN_TAG}"

: "${PDK_ROOT:?Please set PDK_ROOT}"

TOOLS="$ROOT/scripts/lec/rtl_vs_synth"

LIB="$PDK_ROOT/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"

STAGES="$ROOT/results/lec/$TAG/synthesis_checkpoints/stages"

OUT="$ROOT/results/lec/$TAG/rtl_vs_synth"

SYNTH="$ROOT/openlane/risc23_soc/runs/$TAG/results/synthesis/risc23_soc.v"

P04="$OUT/04_techmap"
P05="$OUT/05_abc_fast"
P06="$OUT/06_before_dfflibmap"
P07="$OUT/07_dfflibmap"
P08="$OUT/08_final_mapped"
P09="$OUT/09_synthesis_endpoint"

test -s "$LIB"
test -s "$SYNTH"
test -s "$P04/post_techmap.json"

for F in \
    04_after_abc_fast.il \
    05_before_dfflibmap.il \
    06_after_dfflibmap.il \
    07_final_mapped.il
do
    test -s "$STAGES/$F"
done

for D in "$P05" "$P06" "$P07" "$P08" "$P09"; do

    if [[ -e "$D" ]]; then
        echo "ERROR: Directory already exists: $D"
        exit 1
    fi

done

python3 "$TOOLS/audit_partitions.py" "$P04/eqy_work"

mkdir -p "$P05" "$P06" "$P07" "$P08" "$P09"

prepare_pair() {

    local previous="$1"
    local current="$2"
    local raw_gold="$3"
    local raw_gate="$4"

    cp "$raw_gold" "$current/rtl.json"

    python3 "$TOOLS/prepare_formal.py" \
        "$current" "$raw_gate" \
        | tee "$current/preparation.log"

    cmp "$previous/gate_formal.json" \
        "$current/gold_formal.json"

    echo "PASS: $(basename "$previous") -> $(basename "$current") continuity"
}

normalize_model() {

    local input="$1"
    local output="$2"
    local log="$3"

    yosys -Q -T -p "
        read_json $input
        hierarchy -check -top risc23_soc
        flatten -noscopeinfo
        opt_clean
        check -assert
        write_json $output
    " > "$log" 2>&1
}

echo "===== CHECKPOINT 05: ABC FAST ====="

yosys -Q -T -p "
    read_rtlil $STAGES/04_after_abc_fast.il
    hierarchy -check -top risc23_soc
    write_json $P05/post_abc_fast.json
" > "$P05/elaboration.log" 2>&1

prepare_pair \
    "$P04" "$P05" \
    "$P04/post_techmap.json" \
    "$P05/post_abc_fast.json"

echo "===== CHECKPOINT 06: BEFORE DFFLIBMAP ====="

yosys -Q -T -p "
    read_rtlil $STAGES/05_before_dfflibmap.il
    hierarchy -check -top risc23_soc
    write_json $P06/pre_dfflibmap.json
" > "$P06/elaboration.log" 2>&1

prepare_pair \
    "$P05" "$P06" \
    "$P05/post_abc_fast.json" \
    "$P06/pre_dfflibmap.json"

echo "===== CHECKPOINT 07: DFFLIBMAP ====="

yosys -Q -T -p "
    read_liberty -ignore_miss_func -ignore_miss_dir -ignore_miss_data_latch $LIB
    read_rtlil $STAGES/06_after_dfflibmap.il
    hierarchy -check -top risc23_soc
    write_json $P07/post_dfflibmap.json
" > "$P07/elaboration.log" 2>&1

prepare_pair \
    "$P06" "$P07" \
    "$P06/pre_dfflibmap.json" \
    "$P07/post_dfflibmap.json"

normalize_model \
    "$P07/gate_formal.json" \
    "$P07/gate_normalized.json" \
    "$P07/normalize.log"

echo "===== CHECKPOINT 08: FINAL TECHNOLOGY MAPPING ====="

yosys -Q -T -p "
    read_liberty -ignore_miss_func -ignore_miss_dir -ignore_miss_data_latch $LIB
    read_rtlil $STAGES/07_final_mapped.il
    hierarchy -check -top risc23_soc
    write_json $P08/final_mapped.json
" > "$P08/elaboration.log" 2>&1

prepare_pair \
    "$P07" "$P08" \
    "$P07/post_dfflibmap.json" \
    "$P08/final_mapped.json"

cp "$P07/gate_normalized.json" \
   "$P08/gold_normalized.json"

normalize_model \
    "$P08/gate_formal.json" \
    "$P08/gate_normalized.json" \
    "$P08/normalize.log"

echo "===== CHECKPOINT 09: SYNTHESIS ENDPOINT ====="

python3 - "$P08/final_mapped.json" \
          "$P09/sram_stub.json" <<'PY'
import json
import sys
from pathlib import Path

data = json.loads(Path(sys.argv[1]).read_text())

name = "sram_1rw1r_32_256_8_sky130"

assert name in data["modules"]

stub = {
    "modules": {
        name: data["modules"][name]
    }
}

Path(sys.argv[2]).write_text(
    json.dumps(stub, indent=2)
)

print("SRAM declaration extracted:", name)
PY

yosys -Q -T -p "
    read_liberty -ignore_miss_func -ignore_miss_dir -ignore_miss_data_latch $LIB
    read_json $P09/sram_stub.json
    read_verilog $SYNTH
    hierarchy -check -top risc23_soc
    write_json $P09/original_synthesis.json
" > "$P09/elaboration.log" 2>&1

prepare_pair \
    "$P08" "$P09" \
    "$P08/final_mapped.json" \
    "$P09/original_synthesis.json"

cp "$P08/gate_normalized.json" \
   "$P09/gold_normalized.json"

normalize_model \
    "$P09/gate_formal.json" \
    "$P09/gate_normalized.json" \
    "$P09/normalize.log"

echo "===== GROUP C MODEL PREPARATION PASSED ====="
