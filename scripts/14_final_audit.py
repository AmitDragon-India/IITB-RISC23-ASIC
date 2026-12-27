import sys
import json
import re
import hashlib
import subprocess
from decimal import Decimal
from pathlib import Path

root = Path(__file__).resolve().parent.parent

tag = sys.argv[1]
synth_tag = sys.argv[2]

runs = root / "openlane/risc23_soc/runs"

run = runs / tag
signoff = runs / f"{tag}_signoff"

lec = root / "results/lec"
functional = root / "results/functional" / tag
eco = root / "results/eco" / tag
logs = root / "results/logs"

pre_synth = (
    runs / synth_tag /
    "results/synthesis/risc23_soc.v"
)

synth = run / "results/synthesis/risc23_soc.v"

final = signoff / "results/routing/risc23_soc.nl.v"

eco_netlist = eco / "risc23_soc.eco.nl.v"

gds = signoff / "results/signoff/risc23_soc.gds"

def digest(path):

    assert path.is_file(), f"Missing artifact: {path}"

    h = hashlib.sha256()

    with path.open("rb") as f:
        for block in iter(lambda: f.read(1048576), b""):
            h.update(block)

    return h.hexdigest()

def identical(a, b):

    assert a.is_file() and b.is_file()
    assert a.stat().st_size > 0
    assert a.stat().st_size == b.stat().st_size
    assert digest(a) == digest(b)

def unique(directory, pattern):

    files = sorted(directory.glob(pattern))

    assert len(files) == 1, (
        f"Expected one file: {directory}/{pattern}"
    )

    return files[0]

print("===== FORMAL ENDPOINT CONTINUITY =====")

identical(pre_synth, synth)

replay = (
    lec / synth_tag /
    "synthesis_checkpoints/replays/07_final_mapped/"
    "results/risc23_soc.v"
)

identical(replay, synth)
identical(final, eco_netlist)

if synth_tag != tag:

    implementation = (
        logs / f"{tag}_implementation.log"
    ).read_text()

    assert "PRE-PD FORMAL EQUIVALENCE GATE PASSED" \
        in implementation

print("Verified synthesis -> physical synthesis: PASS")
print("Checkpoint replay -> physical synthesis: PASS")
print("Verified ECO -> signoff netlist: PASS")

print("\n===== FUNCTIONAL REGRESSION AUDIT =====")

tests = set()

for suite, expected in [
    ("dual_sram", 8),
    ("integration", 6)
]:

    rows = (
        functional / suite / "summary.tsv"
    ).read_text().splitlines()[1:]

    assert len(rows) == expected

    for row in rows:

        name, status = row.split("\t")

        assert status == "PASS", name
        assert name not in tests

        tests.add(name)

assert len(tests) == 14

print("Functional tests: 14/14 PASS")

print("\n===== RTL-TO-SYNTHESIS LEC AUDIT =====")

tools = root / "scripts/lec/rtl_vs_synth"

subprocess.run(
    [
        sys.executable,
        str(tools / "audit_chain.py"),
        str(lec / synth_tag / "rtl_vs_synth")
    ],
    check=True
)

print("\n===== SYNTHESIS-TO-FINAL LEC AUDIT =====")

final_lec = lec / tag / "synth_vs_final"

work = final_lec / "eqy_work"

subprocess.run(
    [
        sys.executable,
        str(tools / "audit_partitions.py"),
        str(work)
    ],
    check=True
)

partitions = [
    line for line in
    (work / "partition.list").read_text().splitlines()
    if line.strip()
]

assert len(partitions) == 11486

checksums = (
    final_lec / "input_checksums.txt"
).read_text().splitlines()

assert checksums[0].split()[0] == digest(synth)
assert checksums[1].split()[0] == digest(final)

print("Synthesis-to-final partitions: 11486 PASS")

print("\n===== POST-ROUTE TIMING AUDIT =====")

signlogs = signoff / "logs/signoff"

timing = {}

for corner, pattern in [
    ("RC_min", "*-rcx_mcsta.min.log"),
    ("RC_max", "*-rcx_mcsta.max.log"),
    ("RC_nom", "*-rcx_mcsta.nom.log"),
    ("TT", "*-rcx_sta.log")
]:

    text = unique(signlogs, pattern).read_text(
        errors="replace"
    )

    tns = re.findall(
        r"(?m)^tns\s+(-?\d+(?:\.\d+)?)\s*$",
        text
    )

    wns = re.findall(
        r"(?m)^wns\s+(-?\d+(?:\.\d+)?)\s*$",
        text
    )

    slack = re.findall(
        r"(?m)^worst slack\s+(-?\d+(?:\.\d+)?)\s*$",
        text
    )

    assert tns and wns
    assert len(slack) == 2

    assert all(Decimal(x) == 0 for x in tns)
    assert all(Decimal(x) == 0 for x in wns)

    setup, hold = [Decimal(x) for x in slack]

    assert setup >= 0
    assert hold >= 0

    timing[corner] = {
        "setup_slack_ns": float(setup),
        "hold_slack_ns": float(hold),
        "WNS": float(wns[-1]),
        "TNS": float(tns[-1])
    }

    print(
        f"{corner:8s} "
        f"Setup={setup} ns "
        f"Hold={hold} ns PASS"
    )

reports = signoff / "reports/signoff"

print("\n===== LVS AUDIT =====")

lvs = unique(reports, "*.lvs.rpt").read_text()

assert re.search(
    r"(?m)^Total errors\s*=\s*0\s*$",
    lvs
)

print("LVS errors: 0")

print("\n===== ANTENNA AUDIT =====")

for pattern in [
    "*-antenna_violators.rpt",
    "*-antenna_violators_pins.txt"
]:

    report = unique(reports, pattern)

    assert not report.read_text().strip()

print("Antenna violations: 0")

print("\n===== ECO ROUTING DRC AUDIT =====")

drc = eco / "eco_v2.drc"

assert drc.is_file()
assert drc.stat().st_size == 0

print("ECO routing DRC: 0")

print("\n===== HIERARCHICAL DRC AUDIT =====")

text = (
    logs / f"{tag}_hierarchical_drc.log"
).read_text(errors="replace")

assert "TOTAL DRC MARKERS: 0" in text
assert "SRAM child definitions: 0" in text
assert "===== DRC COMPLETED =====" in text

print("Hierarchical DRC markers: 0")

print("\n===== PDN CONNECTIVITY AUDIT =====")

text = (
    logs / f"{tag}_pdn.log"
).read_text(errors="replace")

for net in ["VPWR", "VGND"]:

    assert f"All PDN stripes on net {net} are connected." in text

    print(f"{net}: CONNECTED")

print("\n===== GDSII ARTIFACT AUDIT =====")

assert gds.is_file()
assert gds.stat().st_size > 0

summary = {
    "run_tag": tag,
    "verified_synthesis_tag": synth_tag,
    "status": "PASS",
    "functional_tests_passed": len(tests),
    "rtl_to_synthesis_partitions": 7285,
    "synthesis_to_final_partitions": 11486,
    "total_lec_partitions": 18771,
    "timing": timing,
    "lvs_errors": 0,
    "antenna_violations": 0,
    "eco_routing_drc_markers": 0,
    "hierarchical_drc_markers": 0,
    "pdn_connectivity": "PASS",
    "synthesis_sha256": digest(synth),
    "final_netlist_sha256": digest(final),
    "gds_sha256": digest(gds),
    "verification_scope": {
        "lec": "Two SRAM macros abstracted at interfaces",
        "drc": "Hierarchical verification with SRAM abstracts",
        "lvs": "LEF-based extraction",
        "pdn": "Connectivity only; not IR-drop signoff",
        "sta": "Reported slack at log precision"
    }
}

out = root / "results/summary"

out.mkdir(parents=True, exist_ok=True)

report = out / f"{tag}.json"

report.write_text(json.dumps(summary, indent=2) + "\n")

print("Summary:", report)

print("\n===== COMPLETE GOLDEN FLOW AUDIT PASSED =====")
