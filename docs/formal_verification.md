# Formal Equivalence Verification

## 1. Verification Objectives

Formal verification establishes equivalence between:

1. The original RTL and synthesized standard-cell netlist.
2. The synthesized netlist and finalized post-route
   ECO netlist.

EQY, Yosys, SAT and PDR-based verification are used.

The verification flow is integrated into the automated
ASIC implementation sequence rather than treated as
an independent post-processing step.

## 2. SRAM Abstraction

The design contains two physical SRAM macros.

For logical equivalence checking, the SRAM macros are
abstracted using equivalent interface cutpoints on
both sides of each comparison.

The used SRAM read-data bits are exposed as corresponding
formal inputs.

Address, data, control, write-mask and clock behavior
at the memory interfaces are included in the verification.

The preparation procedure validates matching
verification interfaces.

This proves equivalence of the modeled logic surrounding
the SRAM macros. It does not prove the internal
transistor-level behavior of the SRAM macros.

## 3. RTL-to-Synthesis Verification Strategy

A direct comparison between the RTL and fully optimized
mapped netlist was difficult because of barriers such as:

- FSM transformations.
- Arithmetic lowering.
- Technology mapping.
- Internal signal renaming.
- Structural optimization.
- Standard-cell mapping.

A checkpoint-based compositional proof strategy was
therefore developed.

Instead of relying on a single monolithic proof,
each major synthesis transformation is independently
verified and the intermediate proof boundaries
are audited for continuity.

## 4. Synthesis Checkpoints

The synthesis replay exports the following RTLIL models:

| RTLIL checkpoint |
|---|
| 01_before_fsm.il |
| 02_after_fsm.il |
| 02b_before_techmap.il |
| 03_after_techmap.il |
| 04_after_abc_fast.il |
| 05_before_dfflibmap.il |
| 06_after_dfflibmap.il |
| 07_final_mapped.il |

The synthesis replay uses the pinned OpenLane synthesis
environment.

The actual synthesized Verilog netlist is also included
as the final verification endpoint.

## 5. Verification Chain

```mermaid
flowchart TD
    A[Original RTL]
    B[Before FSM]
    C[After FSM]
    D[Before Techmap]
    E[After Techmap]
    F[After ABC Fast]
    G[Before DFF Mapping]
    H[After DFF Mapping]
    I[Final Standard-Cell Mapping]
    J[Actual Synthesis Netlist]

    A -->|3258 PASS| B
    B -->|3227 PASS| C
    C -->|484 PASS| D
    D -->|311 PASS| E
    E -->|1 PASS| F
    F -->|1 PASS| G
    G -->|1 PASS| H
    H -->|1 PASS| I
    I -->|1 PASS| J
```

## 6. Proof Results

| Verification stage | Partitions | Passed |
|---|---:|---:|
| RTL vs Pre-FSM | 3258 | 3258 |
| FSM processing | 3227 | 3227 |
| Pre-Techmap optimization | 484 | 484 |
| Technology mapping | 311 | 311 |
| ABC Fast optimization | 1 | 1 |
| Before DFF mapping | 1 | 1 |
| DFF library mapping | 1 | 1 |
| Final technology mapping | 1 | 1 |
| Actual synthesis endpoint | 1 | 1 |
| Total | 7285 | 7285 |

## 7. SAT and PDR Strategies

SAT-based equivalence strategies are used for suitable
partitions.

For more difficult optimization and technology-mapping
comparisons, PDR-based strategies are also employed.

Preprocessing is applied to ensure arithmetic cells
are lowered into forms supported by the selected
proof engines.

The automated audit checks that all expected partitions
have a successful proof status.

An incomplete proof is not accepted as equivalence.

## 8. Register Correspondence and State-Cut Verification

For the mapped logic comparisons, a state-cut
verification methodology is employed.

The methodology identifies corresponding register bits
between the Gold and Gate models.

The correspondence audits check register coverage,
register type consistency and conflicting aliases.

The matched register outputs are replaced by common
state inputs.

The corresponding next-state, clock and reset signals
are exposed as verification outputs.

This allows the comparison to be formulated as a
combinational equivalence problem over the paired
state variables.

The later mapped-stage audits include 590 corresponding
register bits with zero reported correspondence conflicts.

The proof includes the next-state logic and exposed
control signals rather than comparing only the external
output behavior.

Matching is restricted to the intended verification
interface to avoid unrelated internal cutpoints.

## 9. Checkpoint Continuity

Each verification stage is connected to the next through
explicit checkpoint continuity audits.

These audits check the corresponding formal models
and additional normalized-model boundaries where
required.

The actual synthesized netlist is verified against
the final mapped checkpoint.

A synthesis replay endpoint comparison independently
confirms that the replay produces the same synthesized
Verilog netlist.

This connects the proof chain to the netlist used
for physical implementation.

## 10. Synthesis-to-Final Equivalence

Following physical optimization and antenna ECO,
a second EQY comparison is performed.

The Gold design is the synthesized standard-cell netlist.

The Gate design is the finalized ECO netlist.

Physical-only instances that do not participate in the
modeled digital logic are filtered during preparation.

Both SRAM macros use matching formal interface
abstractions.

| Metric | Result |
|---|---:|
| Synthesis-to-final partitions | 11486 |
| Proven partitions | 11486 |
| Failed or incomplete partitions | 0 |

The finalized ECO netlist is subsequently checked against
the netlist used for physical signoff.

## 11. Formal Verification Gates

The master implementation flow contains two
formal equivalence gates.

### Gate 1: Before Physical Design

RTL-to-synthesis verification must pass.

The synthesis netlist generated for physical design
must be identical to the verified synthesis netlist.

Failure prevents floorplanning and all subsequent
physical implementation stages.

### Gate 2: Before Physical Signoff

Synthesis-to-final equivalence verification must pass
on the finalized post-ECO netlist.

Failure prevents the remaining signoff stages.

## 12. Total Verification Results

| Proof chain | Proven partitions |
|---|---:|
| RTL-to-synthesis | 7285 |
| Synthesis-to-final | 11486 |
| Total | 18771 |

The count represents proven partitions across the two
verification chains, not independent functional tests.

All reported partitions passed in the Golden V5
reproduction run.

## 13. Verification Sources

RTL-to-synthesis verification:

- scripts/12_generate_checkpoints.sh
- scripts/13_rtl_vs_synth_lec.sh
- scripts/lec/synthesis_checkpoints/
- scripts/lec/rtl_vs_synth/

Synthesis-to-final verification:

- scripts/11_synth_vs_final_lec.sh
- scripts/lec/prepare_synth_final.py

Final verification audit:

- scripts/14_final_audit.py

Reference verification results:

- verification/golden_v5/

