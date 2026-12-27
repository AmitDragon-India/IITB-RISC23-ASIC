#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

IMAGE="efabless/openlane@sha256:735dcc4c1fe41a44d81b1477f79e480914ada7c201e42716f181e9fa26c5292b"

TAG="${1:?Usage: 09_check_pdn.sh RUN_TAG}"

SIGNOFF="$ROOT/openlane/risc23_soc/runs/${TAG}_signoff"
LOGDIR="$ROOT/results/logs"

test -s "$SIGNOFF/results/routing/risc23_soc.odb"

mkdir -p "$LOGDIR"

docker run --rm \
    -v "$ROOT:/work:ro" \
    -v "$SIGNOFF:/input:ro" \
    --entrypoint /build/bin/openroad \
    "$IMAGE" \
    -no_init \
    -exit /work/scripts/09_check_pdn.tcl \
    2>&1 | tee "$LOGDIR/${TAG}_pdn.log"

