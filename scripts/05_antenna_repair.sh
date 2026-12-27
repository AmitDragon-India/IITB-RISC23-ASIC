#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

: "${PDK_ROOT:?Please set PDK_ROOT}"

IMAGE="openroad/orfs@sha256:a7ac731b1d8e048e3230215d7f55333cd0cc987d89e9b94ac62c8c00243508e9"

OR_BIN="/OpenROAD-flow-scripts/tools/install/OpenROAD/bin/openroad"

TAG="${1:?Usage: 05_antenna_repair.sh RUN_TAG}"

INPUT="$ROOT/openlane/risc23_soc/runs/$TAG"
OUTPUT="$ROOT/results/eco/$TAG"

for F in \
    tmp/merged.nom.lef \
    tmp/17-risc23_soc.sdc \
    tmp/routing/21-global.guide \
    results/routing/risc23_soc.def
do
    if [[ ! -s "$INPUT/$F" ]]; then
        echo "ERROR: Missing input: $INPUT/$F"
        exit 1
    fi
done

mkdir -p "$ROOT/results/eco"

if [[ -e "$OUTPUT" ]]; then
    echo "ERROR: ECO output already exists: $OUTPUT"
    exit 1
fi

mkdir "$OUTPUT"

echo "===== STARTING ANTENNA ECO ====="

docker run --rm \
    -v "$ROOT:/work:ro" \
    -v "$INPUT:/input:ro" \
    -v "$OUTPUT:/output" \
    -v "$PDK_ROOT:/pdks:ro" \
    -v "$ROOT/config/lib:/sramlib:ro" \
    --entrypoint "$OR_BIN" \
    "$IMAGE" \
    -exit /work/scripts/05_antenna_repair.tcl \
    2>&1 | tee "$OUTPUT/repair.log"

test -s "$OUTPUT/risc23_soc.eco_v2.odb"
test -s "$OUTPUT/risc23_soc.eco_v2.def"

echo "===== ECO ARTIFACTS GENERATED ====="

ls -lh "$OUTPUT"
