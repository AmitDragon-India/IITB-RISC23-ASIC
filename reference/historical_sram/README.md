# Historical SKY130 SRAM Physical Views

Macro: sram_1rw1r_32_256_8_sky130

These historical SRAM views are used by the verified
Golden V5 ASIC implementation.

## Upstream Source

Repository:
https://foss-eda-tools.googlesource.com/third_party/shuttle/sky130/mpw-001/slot-037

Commit:
0030882ca7a1d7560fb68fc28acd1f59f206d492

Upstream repository license: Apache License 2.0

A copy of the upstream license is preserved in
`licenses/historical_sram-LICENSE.txt` at the repository root.

## Asset Mapping

| Local asset | Upstream asset |
|---|---|
| lef/sram_1rw1r_32_256_8_sky130_lp1.lef | lef/sram_1rw1r_32_256_8_sky130_lp1.lef |
| maglef/sram_1rw1r_32_256_8_sky130.mag | maglef/sram_1rw1r_32_256_8_sky130.mag |
| gds/sram_1rw1r_32_256_8_sky130.gds | gds/sram_1rw1r_32_256_8_sky130.gds.gz |

All three local assets were independently compared
against the pinned upstream revision using SHA256.

All comparisons passed.

The upstream GDSII file was decompressed without
modifying its layout contents.

These assets are preserved without modifications
to reproduce the Golden V5 implementation.

The SRAM macro geometry is third-party IP and is
not claimed as an original contribution of this project.
