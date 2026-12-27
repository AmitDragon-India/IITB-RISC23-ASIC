#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

: "${PDK_ROOT:?Please set PDK_ROOT}"

IMAGE="efabless/openlane@sha256:735dcc4c1fe41a44d81b1477f79e480914ada7c201e42716f181e9fa26c5292b"

TAG="${1:?Usage: 08_signoff.sh RUN_TAG}"

INPUT="$ROOT/openlane/risc23_soc/runs/$TAG"
ECO="$ROOT/results/eco/$TAG"
SIGNOFF="$ROOT/openlane/risc23_soc/runs/${TAG}_signoff"
LOGDIR="$ROOT/results/logs"

test -s "$INPUT/tmp/17-risc23_soc.sdc"
test -s "$ECO/risc23_soc.eco_legacy.odb"
test -s "$ECO/risc23_soc.eco_final_v2.def"
test -s "$ECO/risc23_soc.eco.nl.v"

if [[ -e "$SIGNOFF" ]]; then
    echo "ERROR: Signoff run already exists: $SIGNOFF"
    exit 1
fi

mkdir -p "$LOGDIR"

docker run --rm \
    -v "$ROOT:/work" \
    -v "$PDK_ROOT:/pdks:ro" \
    -e PDK_ROOT=/pdks \
    -e "GOLDEN_RUN_TAG=$TAG" \
    -w /openlane \
    --entrypoint bash \
    "$IMAGE" \
    -c './flow.tcl -interactive -file /work/scripts/08_signoff.tcl' \
    2>&1 | tee "$LOGDIR/${TAG}_signoff.log"

test -s "$SIGNOFF/results/signoff/risc23_soc.gds"

echo "===== GDSII GENERATED ====="

ls -lh "$SIGNOFF/results/signoff"

