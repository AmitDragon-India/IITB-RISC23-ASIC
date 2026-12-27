#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

: "${PDK_ROOT:?Please set PDK_ROOT}"

IMAGE="efabless/openlane@sha256:735dcc4c1fe41a44d81b1477f79e480914ada7c201e42716f181e9fa26c5292b"

TAG="${1:?Usage: 10_hierarchical_drc.sh RUN_TAG}"

SIGNOFF="$ROOT/openlane/risc23_soc/runs/${TAG}_signoff"
LOGDIR="$ROOT/results/logs"

test -s "$SIGNOFF/results/signoff/risc23_soc.gds"

test -s "$PDK_ROOT/sky130A/libs.tech/magic/sky130A.magicrc"

test -s "$ROOT/reference/historical_sram/maglef/sram_1rw1r_32_256_8_sky130.mag"

mkdir -p "$LOGDIR"

docker run --rm \
    -v "$ROOT:/work:ro" \
    -v "$SIGNOFF:/input:ro" \
    -v "$PDK_ROOT:/pdks:ro" \
    -e PDK_ROOT=/pdks \
    -e PDK=sky130A \
    -e PDKPATH=/pdks/sky130A \
    -w /tmp \
    --entrypoint bash \
    "$IMAGE" \
    -c '
        magic -dnull -noconsole \
            -rcfile /pdks/sky130A/libs.tech/magic/sky130A.magicrc \
            < /work/scripts/10_hierarchical_drc.tcl
    ' 2>&1 | tee "$LOGDIR/${TAG}_hierarchical_drc.log"

grep -Fxq \
    "SRAM child definitions: 0" \
    "$LOGDIR/${TAG}_hierarchical_drc.log"

grep -Fxq \
    "TOTAL DRC MARKERS: 0" \
    "$LOGDIR/${TAG}_hierarchical_drc.log"

grep -Fxq \
    "===== DRC COMPLETED =====" \
    "$LOGDIR/${TAG}_hierarchical_drc.log"

echo "===== HIERARCHICAL DRC PASSED ====="

