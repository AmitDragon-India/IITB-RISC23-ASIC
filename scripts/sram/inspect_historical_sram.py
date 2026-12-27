import pya

macro = "sram_1rw1r_32_256_8_sky130"

files = {
    "ORIGINAL SRAM":
        f"/pdks/sky130A/libs.ref/sky130_sram_macros/gds/{macro}.gds",

    "HISTORICAL SRAM":
        f"/work/reference/historical_sram/gds/{macro}.gds"
}

for name, path in files.items():

    layout = pya.Layout()
    layout.read(path)

    cell = layout.cell(macro)

    if cell is None:
        raise RuntimeError(f"Macro not found: {macro}")

    print(f"\n===== {name} =====")
    print("Database unit:", layout.dbu)

    bbox = cell.bbox()

    print("Bounding box:", bbox.to_dtype(layout.dbu))
    print("Width:", bbox.width() * layout.dbu, "um")
    print("Height:", bbox.height() * layout.dbu, "um")

    print("\nDirect child instances:")

    count = 0

    for inst in cell.each_inst():
        count += 1

        if count <= 12:
            child = layout.cell(inst.cell_index)
            print(child.name, inst.trans)

    print("Total direct child instances:", count)

    if name == "HISTORICAL SRAM":

        met4 = layout.layer(71, 20)
        metal = pya.Region(cell.shapes(met4))

        print("\n===== MET4 POWER STRIPE COVERAGE =====")

        rails = {
            "VDD": (382.470, 3.670, 384.070, 444.680),
            "GND": (384.690, 4.060, 386.310, 452.140)
        }

        for pin, coords in rails.items():

            box = pya.DBox(*coords).to_itype(layout.dbu)
            region = pya.Region(box)

            overlap = region & metal

            coverage = 100 * overlap.area() / region.area()

            print(f"{pin}: {coverage:.2f}% coverage")

print("\n===== INSPECTION COMPLETED =====")
