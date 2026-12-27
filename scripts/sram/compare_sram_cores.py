import pya
from collections import Counter

sram = "sram_1rw1r_32_256_8_sky130"

original = pya.Layout()
original.read(
    f"/pdks/sky130A/libs.ref/sky130_sram_macros/gds/{sram}.gds"
)

historical = pya.Layout()
historical.read(
    f"/work/reference/historical_sram/gds/{sram}.gds"
)

raw = original.cell(sram)
wrapped = historical.cell("pk_" + sram)

def instance_count(cell):
    return sum(1 for _ in cell.each_inst())

def child_counts(layout, cell):
    return Counter(
        layout.cell(i.cell_index).name
        for i in cell.each_inst()
    )

def layer_counts(layout, cell):
    result = {}

    for idx in layout.layer_indices():
        info = layout.get_info(idx)
        n = cell.shapes(idx).size()

        if n:
            result[(info.layer, info.datatype)] = n

    return result

print("===== CORE GEOMETRY =====")

for name, layout, cell in [
    ("Original", original, raw),
    ("Historical", historical, wrapped)
]:
    print(name)
    print("  BBox:", cell.bbox().to_dtype(layout.dbu))
    print("  Direct instances:", instance_count(cell))

a = child_counts(original, raw)
b = child_counts(historical, wrapped)

print("\n===== CHILD INSTANCE COMPARISON =====")
print("Matching child counts:", a == b)

for name in sorted(a.keys() | b.keys()):
    if a[name] != b[name]:
        print(name, "original:", a[name],
              "historical:", b[name])

x = layer_counts(original, raw)
y = layer_counts(historical, wrapped)

print("\n===== DIRECT LAYER COMPARISON =====")
print("Matching shape counts:", x == y)

for layer in sorted(x.keys() | y.keys()):
    if x.get(layer, 0) != y.get(layer, 0):
        print(layer, "original:", x.get(layer, 0),
              "historical:", y.get(layer, 0))

print("\n===== COMPARISON COMPLETED =====")
