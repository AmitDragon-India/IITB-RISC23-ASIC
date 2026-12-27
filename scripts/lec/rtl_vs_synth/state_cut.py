import json
import sys
import re
from pathlib import Path
from collections import defaultdict

root = Path(sys.argv[1])
stage = root.name

configurations = {
    "05_abc_fast": (
        "gold_formal.json",
        "gate_formal.json",
        "net"
    ),
    "06_before_dfflibmap": (
        "gold_formal.json",
        "gate_formal.json",
        "net"
    ),
    "07_dfflibmap": (
        "gold_formal.json",
        "gate_normalized.json",
        "net"
    ),
    "08_final_mapped": (
        "gold_normalized.json",
        "gate_normalized.json",
        "instance"
    ),
    "09_synthesis_endpoint": (
        "gold_normalized.json",
        "gate_normalized.json",
        "net"
    )
}

gold_file, gate_file, mode = configurations[stage]

out = root / "state_cut"
out.mkdir(exist_ok=False)

gold = json.loads((root / gold_file).read_text())
gate = json.loads((root / gate_file).read_text())

g = gold["modules"]["risc23_soc"]
t = gate["modules"]["risc23_soc"]

def registers(top):

    result = {}

    for name, cell in top["cells"].items():

        typ = cell["type"]

        if "dff" not in typ.lower() and "latch" not in typ.lower():
            continue

        m = re.fullmatch(
            r"\$_DFF(E?)_([NP])([NP])([01])([NP])?_",
            typ
        )

        assert m, f"Unsupported register: {typ}"

        enabled, clock, reset, value, enable = m.groups()

        assert bool(enabled) == bool(enable)

        c = cell["connections"]

        expected = {"C", "D", "Q", "R"}

        if enabled:
            expected.add("E")

        assert set(c) == expected
        assert all(len(bits) == 1 for bits in c.values())

        q = c["Q"][0]

        assert isinstance(q, int)
        assert q not in result

        result[q] = (name, cell, m.groups())

    return result

gr = registers(g)
tr = registers(t)

assert len(gr) == len(tr) == 590

forward = defaultdict(set)
reverse = defaultdict(set)

for name in g["netnames"].keys() & t["netnames"].keys():

    gn = g["netnames"][name]
    tn = t["netnames"][name]

    if gn.get("hide_name") or tn.get("hide_name"):
        continue

    if len(gn["bits"]) != len(tn["bits"]):
        continue

    for a, b in zip(gn["bits"], tn["bits"]):

        if a in gr and b in tr:
            forward[a].add(b)
            reverse[b].add(a)

if mode == "instance":

    gi = {v[0]: q for q, v in gr.items()}
    ti = {v[0]: q for q, v in tr.items()}

    assert set(gi) == set(ti)

    names = sorted(gi)

    gorder = [gi[n] for n in names]
    torder = [ti[n] for n in names]

    mapping = dict(zip(gorder, torder))

    for a, candidates in forward.items():
        assert candidates == {mapping[a]}

else:

    assert set(forward) == set(gr)
    assert set(reverse) == set(tr)

    assert all(len(v) == 1 for v in forward.values())
    assert all(len(v) == 1 for v in reverse.values())

    gorder = sorted(gr)

    torder = [
        next(iter(forward[q]))
        for q in gorder
    ]

assert set(gorder) == set(gr)
assert set(torder) == set(tr)

print("===== REGISTER CORRESPONDENCE =====")
print("Method:", mode)
print("Gold registers:", len(gr))
print("Gate registers:", len(tr))
print("Matched registers:", len(gorder))
print("Public-net cross-check:", len(forward))

changes = 0
mapping_report = []

for a, b in zip(gorder, torder):

    gn, gc, gp = gr[a]
    tn, tc, tp = tr[b]

    assert gp[1] == tp[1], "Clock edge mismatch"
    assert gp[3] == tp[3], "Reset value mismatch"

    if stage != "07_dfflibmap":
        assert gp[2] == tp[2], "Reset polarity mismatch"

    if stage in {
        "08_final_mapped",
        "09_synthesis_endpoint"
    }:
        assert gc["type"] == tc["type"]

    if gc["type"] != tc["type"]:
        changes += 1

    mapping_report.append({
        "gold_instance": gn,
        "gate_instance": tn,
        "gold_type": gc["type"],
        "gate_type": tc["type"],
        "gold_q": a,
        "gate_q": b
    })

print("Register type changes:", changes)
print("Correspondence conflicts: 0")
print("Clock edges: MATCH")
print("Reset values: MATCH")

(out / "register_mapping.json").write_text(
    json.dumps(mapping_report, indent=2)
)

def cut_state(top, regs, order):

    qset = set(order)

    for name, net in top["netnames"].items():

        if qset & set(net["bits"]):

            init = net.get("attributes", {}).get("init", "")

            assert not any(x in str(init) for x in "01"), (
                f"Defined register initialization: {name}"
            )

    original_inputs = {
        b
        for p in top["ports"].values()
        if p["direction"] == "input"
        for b in p["bits"]
    }

    assert not (qset & original_inputs)

    used = [
        b
        for n in top["netnames"].values()
        for b in n["bits"]
        if isinstance(b, int)
    ]

    used += [
        b
        for c in top["cells"].values()
        for bits in c["connections"].values()
        for b in bits
        if isinstance(b, int)
    ]

    fresh = max(used) + 1

    next_bits = []
    clock_bits = []
    reset_bits = []

    reset_cache = {}

    def add_cell(name, typ, inputs):

        nonlocal fresh

        assert name not in top["cells"]

        result = fresh
        fresh += 1

        top["cells"][name] = {
            "hide_name": 0,
            "type": typ,
            "parameters": {},
            "attributes": {},
            "port_directions": {
                **{p: "input" for p in inputs},
                "Y": "output"
            },
            "connections": {
                **{p: [b] for p, b in inputs.items()},
                "Y": [result]
            }
        }

        return result

    for i, q in enumerate(order):

        name, cell, params = regs[q]

        enabled, clk_pol, rst_pol, rst_val, en_pol = params

        c = cell["connections"]

        clock_bits.append(c["C"][0])

        r = c["R"][0]

        # Normalize reset activation when crossing
        # the Liberty technology-mapping boundary.

        if stage == "07_dfflibmap" and rst_pol == "N":

            if r not in reset_cache:

                reset_cache[r] = add_cell(
                    f"lec_reset_inverter_{i}",
                    "$_NOT_",
                    {"A": r}
                )

            r = reset_cache[r]

        reset_bits.append(r)

        # Convert DFFE enable semantics into an
        # explicit combinational feedback mux.

        if enabled:

            if en_pol == "P":
                a, b = q, c["D"][0]
            else:
                a, b = c["D"][0], q

            d = add_cell(
                f"lec_enable_mux_{i}",
                "$_MUX_",
                {
                    "A": a,
                    "B": b,
                    "S": c["E"][0]
                }
            )

        else:
            d = c["D"][0]

        next_bits.append(d)

        del top["cells"][name]

    new_ports = {
        "lec_state_q": ("input", order),
        "lec_state_next": ("output", next_bits),
        "lec_state_clock": ("output", clock_bits),
        "lec_state_reset": ("output", reset_bits)
    }

    for name, (direction, bits) in new_ports.items():

        assert name not in top["ports"]
        assert name not in top["netnames"]
        assert len(bits) == 590

        top["ports"][name] = {
            "direction": direction,
            "bits": bits
        }

        top["netnames"][name] = {
            "hide_name": 0,
            "bits": bits,
            "attributes": {}
        }

    assert not registers(top)

    print("Defined initialization: NONE")
    print("Sequential cells remaining: 0")
    print("State input bits:", len(order))
    print("Next-state bits:", len(next_bits))
    print("Clock bits:", len(clock_bits))
    print("Reset bits:", len(reset_bits))
    print("Verification ports:", len(top["ports"]))

print("\n===== GOLD STATE CUT =====")
cut_state(g, gr, gorder)

print("\n===== GATE STATE CUT =====")
cut_state(t, tr, torder)

def signature(top):

    return {
        name: (
            port["direction"],
            len(port["bits"]),
            port.get("offset", 0),
            port.get("upto", 0),
            port.get("signed", 0)
        )
        for name, port in top["ports"].items()
    }

assert signature(g) == signature(t)
assert len(g["ports"]) == 68

# No unresolved hierarchical cells may remain.

for model, top in [(gold, g), (gate, t)]:

    for cell in top["cells"].values():

        assert cell["type"] not in model["modules"]
        assert cell["type"].startswith("$")

    model["modules"] = {"risc23_soc": top}

(out / "gold_comb.json").write_text(
    json.dumps(gold, indent=2)
)

(out / "gate_comb.json").write_text(
    json.dumps(gate, indent=2)
)

ports = sorted(g["ports"])

outputs = sorted(
    name for name, port in g["ports"].items()
    if port["direction"] == "output"
)

port_regex = "|".join(re.escape(p) for p in ports)
output_regex = "|".join(re.escape(p) for p in outputs)

eqy = f"""[gold]
read_json {out}/gold_comb.json
hierarchy -simcheck -top risc23_soc
prep -top risc23_soc -flatten

[gate]
read_json {out}/gate_comb.json
hierarchy -simcheck -top risc23_soc
prep -top risc23_soc -flatten

[match risc23_soc]
gold-nomatch /^(?!(?:{port_regex})$).*$/

[collect risc23_soc]
join /^({output_regex})$/

[partition risc23_soc]
merge /^({output_regex})$/

[strategy simple]
use sat
depth 1
"""

(out / "state_cut.eqy").write_text(eqy)

print("\n===== STATE-CUT PREPARATION PASSED =====")
