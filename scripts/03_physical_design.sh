#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

: "${PDK_ROOT:?Please set PDK_ROOT}"

IMAGE="efabless/openlane@sha256:735dcc4c1fe41a44d81b1477f79e480914ada7c201e42716f181e9fa26c5292b"

TAG="${1:-golden_v3}"

RUNDIR="$ROOT/openlane/risc23_soc/runs/$TAG"
LOGDIR="$ROOT/results/logs"

mkdir -p "$LOGDIR"

if [[ -e "$RUNDIR" ]]; then
    echo "ERROR: Run already exists: $RUNDIR"
    exit 1
fi

docker run --rm \
    -v "$ROOT:/work" \
    -v "$PDK_ROOT:/pdks:ro" \
    -e PDK_ROOT=/pdks \
    -e "GOLDEN_VERIFIED_SYNTH_TAG=${VERIFIED_SYNTH_TAG:-}" \
    -e "GOLDEN_RUN_TAG=$TAG" \
    -w /openlane \
    --entrypoint bash \
    "$IMAGE" \
    -c './flow.tcl -interactive -file /work/scripts/03_physical_design.tcl' \
    2>&1 | tee "$LOGDIR/${TAG}_implementation.log"

echo "===== IMPLEMENTATION ARTIFACTS ====="

for STAGE in synthesis floorplan placement cts routing; do
    echo "===== $STAGE ====="
    ls -lh "$RUNDIR/results/$STAGE"
done
