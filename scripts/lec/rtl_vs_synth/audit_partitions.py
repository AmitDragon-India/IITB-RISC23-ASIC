import sys
from pathlib import Path
from collections import Counter

work = Path(sys.argv[1])

partitions = {
    line.split()[1]
    for line in (work / "partition.list").read_text().splitlines()
    if line.strip()
}

assert partitions, "No verification partitions found"

results = {}

for partition in sorted(partitions):

    statuses = []

    directory = work / "strategies" / partition

    for status in directory.glob("*/status"):
        content = status.read_text().split()

        if content:
            statuses.append(content[0])

    results[partition] = (
        "PASS" if "PASS" in statuses
        else ",".join(statuses) or "MISSING"
    )

counts = Counter(results.values())

print("===== PARTITION STATUS SUMMARY =====")
print("Total partitions:", len(partitions))

for status, count in sorted(counts.items()):
    print(f"{status}: {count}")

for partition, status in results.items():
    if status != "PASS":
        print(partition, status)

assert counts["PASS"] == len(partitions), \
    "Incomplete equivalence proof"

print("===== ALL PARTITIONS PROVEN =====")
