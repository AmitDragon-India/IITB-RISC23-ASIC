import json
import sys
import re
from pathlib import Path

root = Path(sys.argv[1])
work = Path(sys.argv[2])

top = json.loads(
    (root / "gold_comb.json").read_text()
)["modules"]["risc23_soc"]

ports = set(top["ports"])
matched = set()

for line in (work / "matched.ids").read_text().splitlines():

    fields = line.split()

    if len(fields) >= 3 and fields[0] == "risc23_soc":

        assert fields[1] == fields[2], (
            f"Unexpected correspondence: {line}"
        )

        matched.add(fields[1])

missing = ports - matched
unexpected = matched - ports

print("Intended ports:", len(ports))
print("Matched ports:", len(matched))
print("Missing ports:", sorted(missing))
print("Unexpected matches:", sorted(unexpected))

assert len(ports) == 68
assert matched == ports

partitions = [
    line for line in
    (work / "partition.list").read_text().splitlines()
    if line.strip()
]

assert len(partitions) == 1

partition = partitions[0].split()[1]

print("Partitions:", len(partitions))
print("Partition name:", partition)

expected = {
    n: set(range(len(p["bits"])))
    for n, p in top["ports"].items()
    if p["direction"] == "output"
}

actual = {}

for token in partitions[0].split(":", 1)[1].split():

    m = re.fullmatch(
        r"(.+)\[(\d+)(?::(\d+))?\]",
        token
    )

    assert m, f"Unexpected partition output: {token}"

    name, hi, lo = m.groups()

    hi = int(hi)
    lo = int(lo) if lo is not None else hi

    actual.setdefault(name, set()).update(
        range(min(lo, hi), max(lo, hi) + 1)
    )

assert expected == actual, "Incomplete output coverage"

print("Output coverage: COMPLETE")

miter = (
    work / "partitions" / f"{partition}.sv"
).read_text()

header = miter.split("module miter (", 1)[1]
header = header.split(");", 1)[0]

assert re.search(
    r"input\s+\[589:0\]\s+\\__pi_lec_state_q\b",
    header
)

for side in ["gold", "gate"]:

    for signal in ["clock", "next", "reset"]:

        name = f"__po_lec_state_{signal}__{side}"

        assert re.search(
            r"output\s+\[589:0\]\s+\\"
            + re.escape(name) + r"\b",
            header
        ), f"Missing state output: {name}"

print("State inputs: 590")
print("Next-state outputs: 590 per model")
print("Clock outputs: 590 per model")
print("Reset outputs: 590 per model")

print("===== INTERFACE-ONLY STATE CUT VALIDATED =====")
