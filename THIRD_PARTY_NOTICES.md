# Third-Party Components and Acknowledgements

This project uses open-source EDA tools, technology
libraries and SRAM macros.

Third-party components retain their respective
copyrights and applicable licenses.

## 1. Historical SRAM Physical Views

Macro: sram_1rw1r_32_256_8_sky130

Source:
https://foss-eda-tools.googlesource.com/third_party/shuttle/sky130/mpw-001/slot-037

Pinned commit:
0030882ca7a1d7560fb68fc28acd1f59f206d492

Repository license: Apache License 2.0

Included assets:

- Historical SRAM GDSII
- Historical SRAM LEF
- Historical SRAM MAGLEF

All three files were verified against the pinned
upstream source using SHA256.

The historical physical views have not been modified.
The compressed upstream GDSII was decompressed losslessly.

License:
licenses/historical_sram-LICENSE.txt

## 2. OpenRAM SRAM Models

Source:
https://github.com/VLSIDA/sky130_sram_macros

Pinned commit:
965df150c754fe2b3f93a0bd1f9883eb114279b2

Repository license: Apache License 2.0

The original upstream Verilog and TT Liberty models
were verified to be byte-for-byte identical to the
corresponding installed SKY130 PDK models.

### Modified Behavioral Verilog

File:
tb/sram/models/sram_1rw1r_32_256_8_sky130.v

Project modifications, December 2026:

- Memory declaration relocated before procedural blocks.
- Output invalidation assignments changed from blocking
  to nonblocking assignments.
- Hierarchical instance formatting removed from
  selected simulation messages.

### Modified Liberty Timing Model

File:
config/lib/sram_1rw1r_32_256_8_sky130_TT_1p8V_25C.lib

Project modifications, December 2026:

- Corrected data bus ordering.
- Corrected address bus ordering.
- Corrected write-mask bus ordering.
- Removed the nonexistent wmask1 interface.

These modifications address model integration and
interface consistency. They do not represent a new
SRAM circuit characterization.

License:
licenses/openram_sram_macros-LICENSE.txt

## 3. Efabless OpenLane

Source:
https://github.com/The-OpenROAD-Project/OpenLane

OpenLane revision:
30ee1388932eb55a89ad84ee43997bfe3a386421

Included synthesis script:
scripts/lec/synthesis_checkpoints/synth_base.tcl

Original copyright:
Copyright 2020 Efabless Corporation

The original copyright and Apache License 2.0
header are preserved.

The project uses checkpoint instrumentation and
replay scripts to reproduce the synthesis stages
for formal equivalence verification.

License:
licenses/openlane-LICENSE.txt

## 4. SKY130 Technology

Source:
https://github.com/google/skywater-pdk

PDK integration:
https://github.com/RTimothyEdwards/open_pdks

Pinned PDK version:
78b7bc32ddb4b6f14f76883c2e2dc5b5de9d1cbc

Standard-cell library:
sky130_fd_sc_hd

The complete PDK is an external dependency and
is not bundled with this repository.

Generated implementation artifacts contain
SKY130 library cell instances and SRAM geometry.

## 5. EDA Tools

The project uses:

- Yosys
- EQY
- SymbiYosys
- OpenLane
- OpenROAD
- OpenSTA
- Magic
- Netgen
- Verilator
- Icarus Verilog
- KLayout

Their respective developers and contributors
are acknowledged.

Tool executables and Docker images are external
dependencies and are not redistributed directly
through this repository.

## 6. Attribution

The SRAM circuit design, SKY130 technology,
standard-cell libraries and third-party EDA tools
are not claimed as original project contributions.

## 7. SKY130 High-Density Standard Cells

Source:
https://github.com/google/skywater-pdk-libs-sky130_fd_sc_hd

Copyright 2020 The SkyWater PDK Authors

Upstream license: Apache License 2.0

License:
licenses/sky130_fd_sc_hd-LICENSE.txt
