import sys
from pathlib import Path
from collections import Counter

root = Path(sys.argv[1])

stages = [
    ("01_rtl_vs_prefsm", 3258),
    ("02_fsm", 3227),
    ("03_pretechmap", 484),
    ("04_techmap", 311),
    ("05_abc_fast", 1),
    ("06_before_dfflibmap", 1),
    ("07_dfflibmap", 1),
    ("08_final_mapped", 1),
    ("09_synthesis_endpoint", 1)
]

print("===== CHECKPOINT CONTINUITY AUDIT =====")

for (a, _), (b, _) in zip(stages, stages[1:]):

    gate = root / a / "gate_formal.json"
    gold = root / b / "gold_formal.json"

    assert gate.read_bytes() == gold.read_bytes(), (
        f"Checkpoint continuity failure: {a} -> {b}"
    )

    print(f"{a} -> {b}: PASS")

for a, b in [
    ("07_dfflibmap", "08_final_mapped"),
    ("08_final_mapped", "09_synthesis_endpoint")
]:

    gate = root / a / "gate_normalized.json"
    gold = root / b / "gold_normalized.json"

    assert gate.read_bytes() == gold.read_bytes()

    print(f"{a} -> {b}: Normalized continuity PASS")

print("\n===== FINAL PARTITION AUDIT =====")

total = 0

report = [
    "checkpoint\tpartitions\tpassed\tstatus"
]

for index, (stage, expected) in enumerate(stages):

    directory = root / stage

    if index < 4:
        work = directory / "eqy_work"
    else:
        work = directory / "state_cut" / "eqy_work_proof"

    partitions = {
        line.split()[1]
        for line in
        (work / "partition.list").read_text().splitlines()
        if line.strip()
    }

    counts = Counter()

    for name in partitions:

        statuses = []

        for file in (
            work / "strategies" / name
        ).glob("*/status"):

            words = file.read_text().split()

            if words:
                statuses.append(words[0])

        if "PASS" in statuses:
            counts["PASS"] += 1
        else:
            counts["UNRESOLVED"] += 1

    assert len(partitions) == expected
    assert counts["PASS"] == expected
    assert counts["UNRESOLVED"] == 0

    total += counts["PASS"]

    print(f"{stage:25s} {counts['PASS']:6d} PASS")

    report.append(
        f"{stage}\t{expected}\t{counts['PASS']}\tPASS"
    )

assert total == 7285

report.append(f"TOTAL\t{total}\t{total}\tPASS")

(root / "verification_summary.tsv").write_text(
    "\n".join(report) + "\n"
)

print("\nTotal verified partitions:", total)
print("Verified checkpoints:", len(stages))
print("===== ALL RTL-TO-SYNTHESIS CHECKPOINTS PASSED =====")
