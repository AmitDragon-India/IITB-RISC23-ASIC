#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

cd "$ROOT"

TAG="${1:?Usage: run_integration.sh RUN_TAG}"

OUT="$ROOT/results/functional/$TAG/integration"

if [[ -e "$OUT" ]]; then
    echo "ERROR: Directory already exists: $OUT"
    exit 1
fi

mkdir -p "$OUT"

IVERILOG="${IVERILOG:-iverilog}"
VVP="${VVP:-vvp}"

command -v "$IVERILOG"
command -v "$VVP"

rtl_files=()

for F in rtl/*.sv; do

    if [[ "$F" != "rtl/cpu_top.sv" ]]; then
        rtl_files+=("$F")
    fi

done

SRAM="tb/sram/models/sram_1rw1r_32_256_8_sky130.v"
FLASH="tb/qspi/qspi_flash_model.sv"
WRAPPER="tb/dual_sram_wrapper/cpu_top.sv"

total=0
passed=0
failed=0

printf 'test\tstatus\n' > "$OUT/summary.tsv"

run_test() {

    local tb="$1"
    local marker="$2"

    shift 2

    local name
    name="$(basename "$tb" .sv)"

    local build="$OUT/$name"

    mkdir -p "$build"

    total=$((total + 1))

    echo "===== RUNNING: $name ====="

    if ! "$IVERILOG" -g2012 \
        -s "$name" \
        -o "$build/simulation.vvp" \
        "$ROOT/scripts/functional/timescale.v" \
        "$SRAM" \
        "${rtl_files[@]}" \
        "$@" \
        "$tb" \
        > "$build/compile.log" 2>&1
    then

        echo "COMPILE FAIL: $name"

        tail -n 15 "$build/compile.log"

        printf '%s\tCOMPILE_FAIL\n' "$name" \
            >> "$OUT/summary.tsv"

        failed=$((failed + 1))
        return

    fi

    # Select the working directory from the
    # testbench's explicit memory-file paths.

    local simdir="$ROOT"

    if grep -qE '"mem/[^"]+\.(mem|hex)"' "$tb"; then

        simdir="$ROOT"

    elif grep -qE '"[^/"]+\.(mem|hex)"' "$tb"; then

        simdir="$ROOT/mem"

    fi

    echo "Simulation directory: $simdir"

    local rc=0

    (
        cd "$simdir"

        timeout 180 "$VVP" "$build/simulation.vvp"

    ) > "$build/simulation.log" 2>&1 || rc=$?

    if [[ "$rc" -eq 0 ]] &&
       grep -Fq "$marker" "$build/simulation.log" &&
       ! grep -Ei \
            'FATAL:|ERROR:|FAIL:|TIMEOUT:|Assertion failed' \
            "$build/simulation.log"
    then

        echo "PASS: $name"

        printf '%s\tPASS\n' "$name" \
            >> "$OUT/summary.tsv"

        passed=$((passed + 1))

    else

        echo "FAIL: $name (exit code: $rc)"

        tail -n 20 "$build/simulation.log"

        printf '%s\tFAIL\n' "$name" \
            >> "$OUT/summary.tsv"

        failed=$((failed + 1))

    fi

}

run_test \
    tb/sram/tb_sram_macro.sv \
    "PASS: All SRAM functional tests passed"

run_test \
    tb/sram/tb_sram_capture.sv \
    "PASS: Consecutive pipeline captures"

run_test \
    tb/sram/tb_dual_sram_ordering.sv \
    "PASS: Processor restart verified" \
    "$WRAPPER"

run_test \
    tb/sram/tb_boot_subsystem.sv \
    "PASS: Complete subsystem boot test"

run_test \
    tb/qspi/tb_qspi_controller.sv \
    "PASS: All QSPI controller tests passed" \
    "$FLASH"

run_test \
    tb/soc/tb_risc23_soc.sv \
    "PASS: COMPLETE SOC END-TO-END TEST" \
    "$FLASH"

echo "===== INTEGRATION REGRESSION SUMMARY ====="

echo "Total:  $total"
echo "Passed: $passed"
echo "Failed: $failed"

cat "$OUT/summary.tsv"

[[ "$total" -eq 6 ]]
[[ "$failed" -eq 0 ]]

echo "===== INTEGRATION REGRESSION PASSED ====="
