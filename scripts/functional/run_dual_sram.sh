#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

cd "$ROOT"

TAG="${1:?Usage: run_dual_sram.sh RUN_TAG}"

OUT="$ROOT/results/functional/$TAG/dual_sram"

SIM="${VERILATOR:-verilator}"
JOBS="${JOBS:-4}"

unset VERILATOR_ROOT

ulimit -c 0

if [[ -e "$OUT" ]]; then
    echo "ERROR: Regression directory already exists: $OUT"
    exit 1
fi

mkdir -p "$OUT"

"$SIM" --version

total=0
passed=0
failed=0

rtl_files=()

for file in rtl/*.sv; do

    if [[ "$file" != "rtl/cpu_top.sv" ]]; then
        rtl_files+=("$file")
    fi

done

printf 'test\tstatus\n' > "$OUT/summary.tsv"

for tb in tb/tb_*.sv; do

    name="$(basename "$tb" .sv)"
    build="$OUT/$name"

    mkdir -p "$build"

    total=$((total + 1))

    echo "===== RUNNING: $name ====="

    stop_line="$(awk '
        /^[[:space:]]*\$stop;/ {
            print NR
            exit
        }
    ' "$tb")"

    if [[ -z "$stop_line" ]]; then
        echo "ERROR: Expected termination not found"
        exit 1
    fi

    if ! "$SIM" --binary --timing --assert \
        -j "$JOBS" \
        -Wno-fatal -Wno-TIMESCALEMOD \
        --timescale 1ns/1ps \
        --top-module "$name" \
        --Mdir "$build" \
        "${rtl_files[@]}" \
        tb/sram/models/sram_1rw1r_32_256_8_sky130.v \
        tb/dual_sram_wrapper/cpu_top.sv \
        "$tb" \
        > "$build/compile.log" 2>&1
    then

        echo "COMPILATION FAILED: $name"
        tail -n 10 "$build/compile.log"

        printf '%s\tCOMPILE_FAIL\n' "$name" \
            >> "$OUT/summary.tsv"

        failed=$((failed + 1))
        continue

    fi

    log="$build/simulation.log"

    rc=0

    (
        cd "$ROOT/mem"
        timeout 120 "$build/V${name}"
    ) > "$log" 2>&1 || rc=$?

    expected_stop="$tb:$stop_line: Verilog \$stop"

    unexpected_errors="$(
        grep -F '%Error' "$log" \
        | grep -vF "$expected_stop" \
        || true
    )"

    if [[ "$rc" != 124 && "$rc" != 137 ]] &&
       grep -Eq 'PASS|DONE:' "$log" &&
       grep -Fq "$expected_stop" "$log" &&
       ! grep -Eq 'FAIL:|TIMEOUT:|Assertion failed|%Fatal' "$log" &&
       [[ -z "$unexpected_errors" ]]
    then

        echo "PASS: $name"

        printf '%s\tPASS\n' "$name" \
            >> "$OUT/summary.tsv"

        passed=$((passed + 1))

    else

        echo "FAIL: $name (exit code: $rc)"

        tail -n 15 "$log"

        printf '%s\tFAIL\n' "$name" \
            >> "$OUT/summary.tsv"

        failed=$((failed + 1))

    fi

done

echo "===== DUAL SRAM REGRESSION SUMMARY ====="

echo "Total:  $total"
echo "Passed: $passed"
echo "Failed: $failed"

cat "$OUT/summary.tsv"

[[ "$total" -eq 8 ]]
[[ "$failed" -eq 0 ]]

echo "===== DUAL SRAM REGRESSION PASSED ====="
