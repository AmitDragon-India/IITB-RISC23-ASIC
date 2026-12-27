#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

: "${PDK_ROOT:?Please set PDK_ROOT to your installed PDK directory}"

IMAGE="efabless/openlane@sha256:735dcc4c1fe41a44d81b1477f79e480914ada7c201e42716f181e9fa26c5292b"

TAG="${1:-golden_v1}"

LOGDIR="$ROOT/results/logs"
RUNDIR="$ROOT/openlane/risc23_soc/runs/$TAG"

mkdir -p "$LOGDIR"

if [[ -e "$RUNDIR" ]]; then
    echo "ERROR: Run directory already exists: $RUNDIR"
    exit 1
fi

if [[ ! -d "$PDK_ROOT/sky130A" ]]; then
    echo "ERROR: SKY130A PDK not found"
    exit 1
fi

echo "===== STARTING GOLDEN SYNTHESIS ====="

docker run --rm \
    -v "$ROOT:/work" \
    -v "$PDK_ROOT:/pdks:ro" \
    -e PDK_ROOT=/pdks \
    -e "GOLDEN_RUN_TAG=$TAG" \
    -w /openlane \
    --entrypoint bash \
    "$IMAGE" \
    -c './flow.tcl -interactive -file /work/scripts/02_synthesis.tcl' \
    2>&1 | tee "$LOGDIR/${TAG}_synthesis.log"

NETLIST="$RUNDIR/results/synthesis/risc23_soc.v"

if [[ ! -s "$NETLIST" ]]; then
    echo "ERROR: Synthesis netlist not generated"
    exit 1
fi

sha256sum "$NETLIST"

echo "===== SYNTHESIS NETLIST GENERATED ====="

