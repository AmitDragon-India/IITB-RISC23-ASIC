#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

IMAGE="openroad/orfs@sha256:a7ac731b1d8e048e3230215d7f55333cd0cc987d89e9b94ac62c8c00243508e9"

OR_BIN="/OpenROAD-flow-scripts/tools/install/OpenROAD/bin/openroad"

TAG="${1:?Usage: 06_finalize_eco.sh RUN_TAG}"

OUTPUT="$ROOT/results/eco/$TAG"

test -s "$OUTPUT/risc23_soc.eco_v2.odb"
test -s "$OUTPUT/risc23_soc.eco_v2.def"

if [[ ! -f "$OUTPUT/eco_v2.drc" || -s "$OUTPUT/eco_v2.drc" ]]; then
    echo "ERROR: ECO DRC verification failed"
    exit 1
fi

if [[ -e "$OUTPUT/risc23_soc.eco_final_v2.odb" ||
      -e "$OUTPUT/risc23_soc.eco_final_v2.def" ]]; then
    echo "ERROR: Finalized artifacts already exist"
    exit 1
fi

docker run --rm \
    -v "$ROOT:/work:ro" \
    -v "$OUTPUT:/output" \
    --entrypoint "$OR_BIN" \
    "$IMAGE" \
    -exit /work/scripts/06_finalize_eco.tcl \
    2>&1 | tee "$OUTPUT/finalize.log"

test -s "$OUTPUT/risc23_soc.eco_final_v2.odb"
test -s "$OUTPUT/risc23_soc.eco_final_v2.def"

grep -Fq "Diode connectivity errors: 0" "$OUTPUT/finalize.log"
grep -Fq "Found 0 net violations." "$OUTPUT/finalize.log"
grep -Fq "Found 0 pin violations." "$OUTPUT/finalize.log"

echo "===== ECO FINALIZATION PASSED ====="

ls -lh "$OUTPUT"

