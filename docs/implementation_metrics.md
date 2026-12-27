# ASIC Implementation Metrics

All metrics are derived from the verified Golden V5
implementation of the IITB-RISC-23 SoC using SKY130A.

## 1. Design and Synthesis Statistics

| Parameter | Value |
|---|---:|
| Technology | SKY130A (130 nm) |
| Standard-cell library | sky130_fd_sc_hd |
| Target clock frequency | 50 MHz |
| Target clock period | 20 ns |
| Die dimensions | 960 x 640 um |
| Die area | 0.6144 mm² |
| SRAM macros | 2 |
| Individual SRAM dimensions | 386.480 x 456.235 um |
| Combined SRAM footprint | 352651.41 um² |
| Synthesized cells (including SRAMs) | 2777 |
| Synthesized digital cells | 2775 |
| Yosys reported chip area | 369085.09 um² |

## 2. Final Physical Implementation

| Cell category | Instances | LEF footprint (um²) |
|---|---:|---:|
| Functional standard cells | 3024 | 35290.10 |
| SRAM macros | 2 | 352651.41 |
| Antenna diodes | 3215 | 8045.22 |
| Decap cells | 14608 | 133244.04 |
| Filler cells | 5350 | 10766.58 |
| Tap cells | 2684 | 3358.22 |
| Total | 28883 | 543355.56 |

Additional statistics:

- Unique cell masters: 147
- Sequential standard cells: 590
- Top-level physical pins: 42
- Regular nets: 3094
- Special nets: 2

The total component count includes physical-only
instances and must not be interpreted as a logic gate count.

## 3. Routing Statistics

The following metrics were recorded after optimized
detailed routing and before the manual antenna ECO.

| Routing layer | Wire length (um) |
|---|---:|
| li1 | 0 |
| met1 | 102472 |
| met2 | 77675 |
| met3 | 55493 |
| met4 | 3344 |
| met5 | 3667 |
| Total reported wire length | 242653 |

- Total reported wire length: 242.653 mm
- Total vias: 32759
- Detailed routing violations: 0

The router reports independently rounded wire lengths.

## 4. Antenna ECO

| Metric | Before ECO | After ECO |
|---|---:|---:|
| Antenna net violations | 2 | 0 |
| Antenna pin violations | 3 | 0 |

Three additional antenna diodes were inserted during
the final ECO repair.

## 5. Post-Route Timing

| Analysis | Setup slack (ns) | Hold slack (ns) |
|---|---:|---:|
| RC min | 3.37 | 0.16 |
| RC max | 2.75 | 0.16 |
| RC nominal | 3.20 | 0.16 |
| TT | 5.46 | 0.31 |

All reported timing analyses have zero WNS and TNS
at the reported numerical precision.

The SRAM timing model is the corrected TT Liberty model.
Full SRAM PVT characterization was not performed.

## 6. Verification Results

| Verification | Result |
|---|---:|
| Functional regression | 14/14 PASS |
| RTL-to-synthesis LEC | 7285/7285 partitions |
| Synthesis-to-final LEC | 11486/11486 partitions |
| Total LEC partitions across both flows | 18771 |
| LVS errors | 0 |
| Final antenna violations | 0 |
| ECO routing DRC markers | 0 |
| Hierarchical DRC markers | 0 |
| VPWR connectivity | PASS |
| VGND connectivity | PASS |

Verification scope:

- SRAM macros abstracted at their interfaces during LEC.
- Hierarchical physical DRC using SRAM abstracts.
- LEF-based LVS extraction.
- PDN connectivity verification, not IR-drop signoff.

## 7. Reproducibility

Golden V4 and Golden V5 produced:

- Byte-identical synthesis netlists.
- Byte-identical synthesis checkpoints.
- Byte-identical final routed DEF.
- Byte-identical final OpenROAD database.
- Byte-identical final gate-level netlists.
- Identical reported timing and verification results.
- Identical GDSII records after timestamp normalization.

Golden V5 complete flow runtime: 7567 seconds
(2 hours, 6 minutes, 7 seconds).

All 13 reference implementation artifacts are covered by
the checksum manifest:

`verification/golden_v5/artifacts.sha256`
