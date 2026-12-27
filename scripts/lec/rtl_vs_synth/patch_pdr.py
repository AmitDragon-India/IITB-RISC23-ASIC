import sys
from pathlib import Path

work = Path(sys.argv[1])

configs = sorted(
    work.glob("strategies/*/pdr/*.sby")
)

assert configs, "No PDR configurations generated"

patch = [
    "techmap t:$alu t:$macc t:$macc_v2",
    "opt_clean"
]

patched = 0

for config in configs:

    text = config.read_text()
    lines = text.splitlines()

    assert patch[0] not in lines, (
        f"Configuration already patched: {config}"
    )

    positions = [
        i for i, line in enumerate(lines)
        if line.startswith("xprop ")
    ]

    assert len(positions) == 1, (
        f"Unexpected xprop commands: {config}"
    )

    original = config.with_suffix(".sby.original")
    original.write_text(text)

    index = positions[0]

    lines[index:index] = patch

    config.write_text("\n".join(lines) + "\n")

    patched += 1

print("PDR configurations found:", len(configs))
print("PDR configurations patched:", patched)

assert patched == len(configs)

print("===== PDR PREPROCESSING PASSED =====")
