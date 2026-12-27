import json
import sys
from pathlib import Path

root = Path(__file__).resolve().parent

stage = sys.argv[1]
output = Path(sys.argv[2])

manifest = json.loads(
    (root / "checkpoints.json").read_text()
)

assert stage in manifest, f"Unknown checkpoint: {stage}"

base = (root / "synth_base.tcl").read_text().splitlines(keepends=True)

entry = manifest[stage]
index = entry["insert_at"]

generated = (
    base[:index]
    + entry["commands"]
    + base[index:]
)

output.write_text("".join(generated))

print(f"Generated checkpoint script: {stage}")
