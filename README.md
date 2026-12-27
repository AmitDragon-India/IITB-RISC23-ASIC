# IITB-RISC-23 — RTL-to-GDSII ASIC Implementation

A complete RTL design, SoC integration, formal equivalence
verification and physical implementation project for a 16-bit,
six-stage pipelined IITB-RISC-23 processor using the SKY130
technology and open-source EDA tools.

The project includes dual SRAM integration, QSPI boot,
logic synthesis, physical design, timing closure, antenna
ECO, formal equivalence checking and physical verification.

The complete implementation flow is automated through a
single master script and has been independently rerun to
verify reproducibility.

## Final Physical Layout

![Final routed IITB-RISC-23 SoC](docs/images/final_routing.png)

*Final Golden V5 GDSII layout visualized in KLayout.
The two SRAM macros are surrounded by standard-cell
logic, signal interconnects and the power distribution
network. Metal layers 1 through 5 are displayed.*

## Design Specifications

| Parameter | Specification |
|---|---|
| Processor architecture | IITB-RISC-23 |
| Datapath width | 16 bits |
| Pipeline depth | 6 stages |
| Pipeline stages | IF, ID, RF, EX, MEM, WB |
| Top-level module | risc23_soc |
| Technology | SKY130A |
| Standard-cell library | sky130_fd_sc_hd |
| Target frequency | 50 MHz |
| Clock period | 20 ns |
| Memory architecture | Separate instruction and data SRAM |
| Physical SRAM configuration | Two 256 x 32-bit macros |
| Usable instruction memory | 512 bytes |
| Usable data memory | 512 bytes |
| Boot interface | External QSPI flash |
| Die dimensions | 960 x 640 um |
| Die area | 0.6144 mm² |
| Configured core dimensions | 940 x 620 um |

## System Architecture

```mermaid
flowchart TD
    FLASH[External QSPI Flash]
    QSPI[QSPI Controller]
    BOOT[Boot Controller]
    IMEM[Instruction SRAM]
    DMEM[Data SRAM]
    CPU[16-bit Six-stage Processor]

    FLASH <-->|QSPI| QSPI
    BOOT <-->|Request / Response| QSPI
    BOOT -->|Instruction image| IMEM
    BOOT -->|Data image| DMEM
    BOOT -->|Boot completion / CPU release| CPU
    CPU -->|Instruction address| IMEM
    IMEM -->|Instruction data| CPU
    CPU <-->|Load / Store| DMEM
```

## Automated Implementation Flow

```mermaid
flowchart TD
    A[RTL and Functional Verification]
    B[Logic Synthesis]
    C[Synthesis Checkpoint Generation]
    D{RTL-to-Synthesis LEC}
    E[Floorplanning and Power Planning]
    F[Placement]
    G[Clock Tree Synthesis]
    H[Optimized Routing]
    I[Antenna ECO and Database Finalization]
    J{Synthesis-to-Final LEC}
    K[Parasitic Extraction and STA]
    L[GDSII Generation and Physical Verification]
    M[Final Verification Audit]
    N[Verified GDSII]
    X[Stop on Verification Failure]

    A --> B --> C --> D
    D -->|PASS| E
    D -->|FAIL| X
    E --> F --> G --> H --> I --> J
    J -->|PASS| K
    J -->|FAIL| X
    K --> L --> M --> N
```

Formal equivalence is enforced before physical implementation
and again after the antenna ECO, before physical signoff.

## Final Implementation Results

Reference run: `golden_v5`

| Verification metric | Result |
|---|---:|
| Functional regression | 14 / 14 PASS |
| RTL-to-synthesis LEC checkpoints | 9 |
| RTL-to-synthesis proven partitions | 7,285 |
| Synthesis-to-final proven partitions | 11,486 |
| Total proven partitions | 18,771 |
| LVS errors | 0 |
| Antenna violations | 0 |
| ECO routing DRC markers | 0 |
| Hierarchical DRC markers | 0 |
| PDN connectivity | PASS |
| Complete automated flow runtime | 2 h 6 min 7 s |

### Post-Route Timing

Target clock period: 20 ns (50 MHz).

| Analysis | Setup slack (ns) | Hold slack (ns) |
|---|---:|---:|
| RC minimum | +3.37 | +0.16 |
| RC maximum | +2.75 | +0.16 |
| RC nominal | +3.20 | +0.16 |
| TT | +5.46 | +0.31 |

Reported WNS and TNS are zero at the recorded log precision.

### Reproducibility

Golden V4 and Golden V5 produced:

- Identical synthesis netlists.
- Eight byte-identical synthesis RTLIL checkpoints.
- Identical final gate-level netlists.
- Byte-identical final DEF files.
- Byte-identical OpenDB databases.
- Identical reported timing and verification results.
- Identical GDSII records after timestamp normalization.

The complete flow was reproduced without reusing the
previous physical implementation checkpoints.

## Engineering Contributions

- RTL verification using Verilator and Icarus Verilog.
- Integration of two physical SRAM macros.
- QSPI-based instruction and data memory boot.
- SRAM interface and Liberty model consistency corrections.
- Checkpoint-based formal equivalence verification using EQY.
- SAT and PDR-based equivalence proofs.
- Register correspondence and state-cut verification.
- Manual SRAM macro placement and power planning.
- Routing optimization and antenna repair ECO.
- Post-ECO functional equivalence verification.
- Multi-corner parasitic extraction and timing analysis.
- Automated validation and reproducibility checks.

## Quick Start

Configure the required OSS CAD Suite, Docker images and
SKY130A PDK before launching the flow.

```bash
export PDK_ROOT=/path/to/pdks

./scripts/00_check_environment.sh

./run_flow.sh my_first_run
```

The master script stops on an unsuccessful verification stage
and refuses to overwrite an existing run.

## Verification Scope

- Logical equivalence abstracts both SRAM macros at their
  interfaces using matching cutpoints.
- Hierarchical DRC uses SRAM abstract views.
- LVS uses LEF-based extraction.
- PDN verification checks connectivity, not IR drop or
  electromigration.
- Timing results are based on the configured timing models,
  external interface assumptions and reported numerical precision.

These results represent the documented implementation and
verification scope, not unrestricted foundry tapeout signoff.

## Repository Structure

| Directory | Description |
|---|---|
| rtl/ | Processor and SoC RTL |
| tb/ | Functional and integration testbenches |
| mem/ | Programs and boot memory images |
| constraints/ | Timing constraints |
| config/ | SRAM black-box and corrected timing model |
| reference/ | Historical SRAM physical views |
| openlane/ | Physical implementation configuration |
| scripts/ | Automated implementation and verification |
| docs/ | Technical documentation |
| verification/ | Reference results and checksums |

## Technical Documentation

- [Processor and SoC Architecture](docs/architecture.md)

- [Physical Implementation Methodology](docs/implementation_flow.md)
- [Formal Equivalence Verification](docs/formal_verification.md)
- [Physical Signoff and Timing Verification](docs/physical_signoff.md)
- [Environment Setup and Reproducibility](docs/reproducibility.md)
- [ASIC Implementation Metrics](docs/implementation_metrics.md)
- [Third-Party Notices and Acknowledgements](THIRD_PARTY_NOTICES.md)
- [Historical SRAM Provenance](reference/historical_sram/README.md)

## Project Origin

This project extends my original IITB-RISC-23
six-stage pipelined processor, individually developed
as part of the EE-739 (Processor Design) course
at IIT Bombay.

Original processor repository:

[IITB-RISC-23 Processor](https://github.com/AmitDragon-India/IITB-RISC-23-Processor)

While the original project focuses on processor
microarchitecture, RTL design and functional verification,
this repository focuses on SRAM-based SoC integration
and reproducible RTL-to-GDSII ASIC implementation.

The extended implementation includes QSPI boot,
dual SRAM integration, logic synthesis, formal
equivalence verification, physical design, timing
analysis, antenna ECO and physical verification.

## Author

Amit Chaudhari

M.Tech, Electrical Engineering, IIT Bombay (2025)


## License

Copyright 2026 Amit Chaudhari.

Original project contributions are licensed under
the Apache License, Version 2.0.

Third-party components retain their respective
copyrights and applicable licenses.

See [LICENSE](LICENSE) and
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
