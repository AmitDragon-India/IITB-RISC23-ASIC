# Processor and SoC Architecture

## 1. Processor Core

The IITB-RISC-23 processor is a 16-bit pipelined
processor organized into six stages.

| Stage | Function |
|---|---|
| IF | Instruction fetch |
| ID | Instruction decoding |
| RF | Register-file access and operand preparation |
| EX | Arithmetic, logical and branch operations |
| MEM | Data-memory access |
| WB | Register writeback |

The processor includes forwarding logic, load-use hazard
handling, pipeline registers and condition-code support.

## 2. SoC Hierarchy

```text
risc23_soc
├── u_qspi       : qspi_controller
├── u_boot       : boot_controller
└── u_subsystem  : risc23_subsystem
    ├── u_core   : cpu_core_dual_sram
    ├── u_imem   : Instruction SRAM
    └── u_dmem   : Data SRAM
```

The synthesis top-level module is risc23_soc.

## 3. SRAM Integration

Both SRAM instances use the physical macro:

sram_1rw1r_32_256_8_sky130

Each macro contains 256 words of 32 bits and supports:

- Port 0: Read/write access.
- Port 1: Read-only access.
- Four byte-write mask signals on Port 0.

The processor uses the lower 16 bits of each word.
The active write mask is 4'b0011.

| Memory | Physical capacity | Usable capacity |
|---|---:|---:|
| Instruction SRAM | 1024 bytes | 512 bytes |
| Data SRAM | 1024 bytes | 512 bytes |
| Total | 2048 bytes | 1024 bytes |

The upper 16 bits are not used by the processor.

### Instruction SRAM

| Port | Function |
|---|---|
| Port 0 | Instruction image writes during boot |
| Port 1 | Instruction fetch during processor execution |

### Data SRAM

| Port | Function |
|---|---|
| Port 0 | Boot image writes and CPU load/store access |
| Port 1 | Disabled |

A request multiplexer selects between the boot controller
and processor data-memory interface.

### Address Mapping

The CPU exposes 16-bit memory addresses.

The SRAM word address is derived using address bits [8:1],
which select one of 256 locations.

The implemented memory interface does not use the
higher address bits for address-range decoding.

## 4. QSPI Boot Architecture

The external flash interface includes:

- Chip-select output.
- Serial clock output.
- Four-bit data input.
- Four-bit data output.
- Four-bit output-enable control.

The boot controller communicates with the QSPI controller
through a request/response handshake.

QSPI requests use a 24-bit address, and returned boot
data is transferred as 16-bit words.

## 5. Boot and Processor Release

1. System reset initializes the boot and CPU subsystem.
2. The boot controller requests instruction and data images.
3. Instruction words are written to instruction SRAM.
4. Data words are written to data SRAM.
5. Boot completion sets the boot-loaded state.
6. The instruction SRAM read port is enabled for prefetch.
7. The processor is released from its internal reset.
8. Normal instruction execution and load/store operations begin.

The integrated SoC regression verifies 512 QSPI
transactions and 512 SRAM boot writes, both complete memory
images, initial instruction prefetch and CPU execution.

## 6. Debug Interfaces

| Signal | Description |
|---|---|
| boot_done | Boot completion status |
| cpu_running | Processor release status |
| rf_we_commit_dbg | Register writeback enable |
| rf_waddr_commit_dbg | Register writeback address |
| rf_wdata_commit_dbg | Register writeback data |
| ccr_C_dbg | Carry condition-code flag |
| ccr_Z_dbg | Zero condition-code flag |

These interfaces support functional verification and
observation of architectural state updates.

## 7. Physical Macro Placement

The SRAM macro dimensions are:

386.480 um x 456.235 um

| Instance | X (um) | Y (um) | Orientation |
|---|---:|---:|---|
| u_subsystem.u_imem | 40 | 100 | N |
| u_subsystem.u_dmem | 510 | 100 | N |

The macros are manually placed in a 960 um x 640 um die.

Power connections are defined through explicit macro
power hooks between VPWR/VGND and the SRAM vdd/gnd pins.

## 8. RTL Organization

The rtl/ directory preserves the original processor
RTL, intermediate integration variants and final SoC RTL.

The actual synthesizable source list is defined explicitly
in openlane/risc23_soc/config.tcl.

The final ASIC implementation uses cpu_core_dual_sram,
risc23_subsystem and risc23_soc.

