#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

IMAGE="efabless/openlane@sha256:735dcc4c1fe41a44d81b1477f79e480914ada7c201e42716f181e9fa26c5292b"

TAG="${1:?Usage: 07_convert_legacy.sh RUN_TAG}"

INPUT="$ROOT/openlane/risc23_soc/runs/$TAG"
OUTPUT="$ROOT/results/eco/$TAG"

test -s "$INPUT/tmp/merged.nom.lef"
test -s "$OUTPUT/risc23_soc.eco_final_v2.def"

if [[ -e "$OUTPUT/risc23_soc.eco_legacy.odb" ||
      -e "$OUTPUT/risc23_soc.eco.nl.v" ]]; then
    echo "ERROR: Legacy conversion artifacts already exist"
    exit 1
fi

docker run --rm \
    --user "$(id -u):$(id -g)" \
    -v "$ROOT:/work:ro" \
    -v "$INPUT:/input:ro" \
    -v "$OUTPUT:/output" \
    --entrypoint /build/bin/openroad \
    "$IMAGE" \
    -no_init \
    -exit /work/scripts/07_convert_legacy.tcl \
    2>&1 | tee "$OUTPUT/legacy_conversion.log"

test -s "$OUTPUT/risc23_soc.eco_legacy.odb"
test -s "$OUTPUT/risc23_soc.eco.nl.v"

echo "===== LEGACY DESIGN ARTIFACTS GENERATED ====="

ls -lh \
    "$OUTPUT/risc23_soc.eco_legacy.odb" \
    "$OUTPUT/risc23_soc.eco.nl.v"

