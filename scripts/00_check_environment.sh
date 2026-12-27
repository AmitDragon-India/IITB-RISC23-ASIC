#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

: "${PDK_ROOT:?Set PDK_ROOT to your installed SKY130 PDK directory}"

unset VERILATOR_ROOT

echo "===== HOST TOOLS ====="

for TOOL in \
    docker python3 yosys eqy sby \
    verilator iverilog vvp \
    make g++ timeout sha256sum
do

    command -v "$TOOL" || {
        echo "ERROR: Missing dependency: $TOOL"
        exit 1
    }

done

echo "===== TOOL VERSIONS ====="

yosys -V
eqy --version
sby --version
verilator --version
iverilog -V 2>/dev/null | sed -n '1p'

echo "===== DOCKER IMAGES ====="

OPENLANE="efabless/openlane@sha256:735dcc4c1fe41a44d81b1477f79e480914ada7c201e42716f181e9fa26c5292b"

OPENROAD="openroad/orfs@sha256:a7ac731b1d8e048e3230215d7f55333cd0cc987d89e9b94ac62c8c00243508e9"

docker info > /dev/null

for IMAGE in "$OPENLANE" "$OPENROAD"; do

    docker image inspect "$IMAGE" \
        --format '{{.Id}}'

    echo "PASS: $IMAGE"

done

echo "===== PDK VALIDATION ====="

test -d "$PDK_ROOT/sky130A"

echo "PDK location:"
realpath "$PDK_ROOT/sky130A"

LIB="$PDK_ROOT/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"

test -s "$LIB"

sha256sum "$LIB"

echo "===== PROJECT INPUTS ====="

for F in \
    rtl/risc23_soc.sv \
    config/sram_blackbox.v \
    constraints/risc23_soc.sdc \
    openlane/risc23_soc/config.tcl \
    openlane/risc23_soc/macro_placement.cfg \
    config/lib/sram_1rw1r_32_256_8_sky130_TT_1p8V_25C.lib \
    reference/historical_sram/gds/sram_1rw1r_32_256_8_sky130.gds \
    mem/soc_boot_test.hex
do

    test -s "$ROOT/$F" || {
        echo "ERROR: Missing project input: $F"
        exit 1
    }

    echo "PASS: $F"

done

echo "===== AVAILABLE DISK SPACE ====="

df -h "$ROOT"

echo "===== ENVIRONMENT CHECK PASSED ====="
