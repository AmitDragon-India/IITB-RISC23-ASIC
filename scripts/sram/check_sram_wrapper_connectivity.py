import pya
from collections import defaultdict

sram = "sram_1rw1r_32_256_8_sky130"

layout = pya.Layout()
layout.read(
    f"/work/reference/historical_sram/gds/{sram}.gds"
)

top = layout.cell(sram)

layers = {
    "met3": (70, 20),
    "met4": (71, 20)
}

def read_pins(path, offset=0):
    pins = defaultdict(lambda: defaultdict(pya.Region))
    pin = None
    layer = None

    with open(path) as f:
        for line in f:
            p = line.split()

            if not p:
                continue

            if p[0] == "PIN":
                pin = p[1]

            elif pin and p[0] == "LAYER":
                layer = p[1]

            elif pin and p[0] == "RECT" and layer in layers:
                coords = [float(v) + offset for v in p[1:5]]
                box = pya.DBox(*coords).to_itype(layout.dbu)
                pins[pin][layer].insert(box)

            elif pin and p[0] == "END" and len(p) > 1:
                if p[1] == pin:
                    pin = None

    return pins

core_pins = read_pins(
    f"/work/config/lef/{sram}.lef", offset=5
)

wrapper_pins = read_pins(
    f"/work/reference/historical_sram/lef/{sram}_lp1.lef"
)

# Identify physically connected metal components.
components = []

for name, number in layers.items():
    idx = layout.layer(*number)
    region = pya.Region(top.shapes(idx))
    region.merge()

    for polygon in region.each_merged():
        components.append((name, pya.Region(polygon)))

# Union-find for connections through VIA3.
parent = list(range(len(components)))

def root(i):
    while parent[i] != i:
        parent[i] = parent[parent[i]]
        i = parent[i]
    return i

def union(i, j):
    parent[root(i)] = root(j)

def overlaps(a, b):
    return not (a & b).is_empty()

via3 = pya.Region(top.shapes(layout.layer(70, 44)))
via3.merge()

via_count = 0

for polygon in via3.each_merged():
    via_count += 1
    via = pya.Region(polygon)

    lower = []
    upper = []

    for i, (name, metal) in enumerate(components):
        if overlaps(via, metal):
            if name == "met3":
                lower.append(i)
            elif name == "met4":
                upper.append(i)

    for i in lower:
        for j in upper:
            union(i, j)

def map_pins(pins):
    result = defaultdict(set)

    for pin, geometries in pins.items():
        for i, (layer, metal) in enumerate(components):
            if layer in geometries:
                if overlaps(metal, geometries[layer]):
                    result[pin].add(root(i))

    return result

outer = map_pins(wrapper_pins)
inner = map_pins(core_pins)

print("===== WRAPPER CONNECTIVITY =====")
print("Metal components:", len(components))
print("VIA3 regions:", via_count)

passed = 0
failed = 0

for pin in sorted(wrapper_pins):

    reached = {
        name for name, groups in inner.items()
        if outer[pin] & groups
    }

    if reached == {pin} and outer[pin] <= inner[pin]:
        passed += 1

        if pin in ("vdd", "gnd"):
            print(f"PASS: {pin} -> core {pin}")

    else:
        failed += 1
        print(
            f"CHECK: {pin}, "
            f"reached core pins = {sorted(reached)}"
        )

print("\n===== SUMMARY =====")
print("Wrapper pins verified:", passed)
print("Pins requiring investigation:", failed)
