import pya
from collections import Counter

sram = "sram_1rw1r_32_256_8_sky130"

a = pya.Layout()
a.read(
    f"/pdks/sky130A/libs.ref/sky130_sram_macros/gds/{sram}.gds"
)

b = pya.Layout()
b.read(
    f"/work/reference/historical_sram/gds/{sram}.gds"
)

assert a.dbu == b.dbu, "Database units differ"

def geometry(layout, cell):
    result = Counter()

    for idx in layout.layer_indices():
        info = layout.get_info(idx)

        for shape in cell.shapes(idx).each():
            key = (
                info.layer,
                info.datatype,
                str(shape)
            )
            result[key] += 1

    return result

def instances(layout, cell):
    result = Counter()

    for inst in cell.each_inst():
        key = (
            layout.cell(inst.cell_index).name,
            str(inst.cplx_trans),
            inst.na,
            inst.nb,
            str(inst.a),
            str(inst.b)
        )
        result[key] += 1

    return result

pending = [(a.cell(sram), b.cell("pk_" + sram))]
visited = set()
mismatches = []

while pending:

    ca, cb = pending.pop()

    key = (ca.name, cb.name)

    if key in visited:
        continue

    visited.add(key)

    if geometry(a, ca) != geometry(b, cb):
        mismatches.append((key, "Geometry differs"))

    ia = instances(a, ca)
    ib = instances(b, cb)

    if ia != ib:
        mismatches.append((key, "Instances differ"))

    children = {item[0] for item in ia}

    for name in children:
        child_a = a.cell(name)
        child_b = b.cell(name)

        if child_b is None:
            mismatches.append((name, "Missing child"))
        else:
            pending.append((child_a, child_b))

print("\n===== HIERARCHICAL COMPARISON =====")
print("Cells compared:", len(visited))
print("Mismatches:", len(mismatches))

for item in mismatches[:20]:
    print(item)

if not mismatches:
    print("PASS: Hierarchical geometry and instances match")
else:
    print("Further investigation required")
