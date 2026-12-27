import json
import re
import sys
from pathlib import Path
from collections import defaultdict

directory = Path(sys.argv[1])

physical = re.compile(
    r"sky130_(?:fd|ef)_sc_hd__"
    r"(?:fill_\d+|decap_\d+|tapvpwrvgnd_\d+|diode_2)"
)

input_pins = {
    "addr0": 8,
    "addr1": 8,
    "clk0": 1,
    "clk1": 1,
    "csb0": 1,
    "csb1": 1,
    "din0": 32,
    "web0": 1,
    "wmask0": 4
}

macros = {
    "u_subsystem.u_imem": "imem",
    "u_subsystem.u_dmem": "dmem"
}

def prepare(path):
    data = json.loads(path.read_text())
    top = data["modules"]["risc23_soc"]
    cells = top["cells"]
    ports = top["ports"]
    nets = top["netnames"]

    removed = 0

    for name in list(cells):
        if physical.fullmatch(cells[name]["type"]):
            del cells[name]
            removed += 1

    print("\nDesign:", path.name)
    print("Physical-only instances removed:", removed)

    users = defaultdict(set)

    for name, cell in cells.items():
        for pin, bits in cell["connections"].items():
            for i, bit in enumerate(bits):
                users[bit].add((name, pin, i))

    for name, port in ports.items():
        for i, bit in enumerate(port["bits"]):
            users[bit].add(("TOP", name, i))

    input_bits = {
        b for p in ports.values()
        if p["direction"] == "input"
        for b in p["bits"]
    }

    cutpoints = set()

    def add_port(name, direction, bits):
        assert name not in ports and name not in nets

        if direction == "input":
            for b in bits:
                assert isinstance(b, int), (name, b)
                assert b not in input_bits, (name, b)
                input_bits.add(b)

        ports[name] = {
            "direction": direction,
            "bits": bits
        }

        nets[name] = {
            "hide_name": 0,
            "bits": bits,
            "attributes": {}
        }

        cutpoints.add((name, direction, len(bits)))

    for instance, short in macros.items():
        macro = cells[instance]

        assert macro["type"] == \
            "sram_1rw1r_32_256_8_sky130"

        connections = macro["connections"]

        for pin, width in input_pins.items():
            bits = connections[pin]
            assert len(bits) == width

            add_port(
                f"lec_{short}_{pin}",
                "output",
                bits
            )

        for pin in ["dout0", "dout1"]:
            used = []

            for i, bit in enumerate(connections.get(pin, [])):
                others = users[bit] - {(instance, pin, i)}

                if others:
                    add_port(
                        f"lec_{short}_{pin}_{i}",
                        "input",
                        [bit]
                    )
                    used.append(i)

            print(f"{short}/{pin}: used bits = {used}")

        assert not (
            set(connections)
            - set(input_pins)
            - {"dout0", "dout1"}
        )

        del cells[instance]

    print("SRAM macros abstracted:", len(macros))
    print("Remaining functional cells:", len(cells))
    print("Cutpoint ports:", len(cutpoints))

    return data, cutpoints

gold, gold_cuts = prepare(directory / "synth.json")
gate, gate_cuts = prepare(Path(sys.argv[2]))

assert gold_cuts == gate_cuts, "SRAM cutpoint mismatch"

def port_signature(data):
    ports = data["modules"]["risc23_soc"]["ports"]

    return {
        name: (
            p["direction"],
            len(p["bits"]),
            p.get("offset", 0),
            p.get("upto", 0),
            p.get("signed", 0)
        )
        for name, p in ports.items()
    }

assert port_signature(gold) == port_signature(gate), \
    "Top-level interface mismatch"

(directory / "gold_formal.json").write_text(json.dumps(gold))
(directory / "gate_formal.json").write_text(json.dumps(gate))

print("\n===== PREPARATION PASSED =====")
print("Matching SRAM cutpoints confirmed.")
print("Matching verification interfaces confirmed.")
