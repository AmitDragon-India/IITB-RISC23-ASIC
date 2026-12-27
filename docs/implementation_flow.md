# ASIC Physical Implementation Methodology

## 1. Implementation Strategy

The design was implemented using OpenLane and OpenROAD
with the SKY130A PDK and sky130_fd_sc_hd standard-cell
library.

The flow targets a 20 ns clock period (50 MHz).

The implementation uses an explicitly defined RTL source
list, fixed floorplan dimensions, manual SRAM placement,
timing constraints and automated verification gates.

## 2. Logic Synthesis

Logic synthesis is performed using Yosys and ABC through
the pinned OpenLane environment.

The two SRAM instances are treated as black-box macros
during synthesis.

The synthesis process includes:

- RTL elaboration.
- Process and memory lowering.
- Logic optimization.
- FSM processing.
- Technology mapping.
- ABC logic optimization.
- Sequential-cell mapping.
- Standard-cell mapping.
- Gate-level netlist generation.

Eight intermediate RTLIL checkpoints are generated using
a separate synthesis replay procedure.

The replayed synthesis endpoint is checked against the
actual synthesis output.

RTL-to-synthesis formal equivalence must pass before
physical implementation proceeds.

## 3. Floorplanning

| Parameter | Value |
|---|---|
| Die area | 960 x 640 um |
| Configured core area | 940 x 620 um |
| Core boundary | (10, 10) to (950, 630) um |
| SRAM macro dimensions | 386.480 x 456.235 um |
| Number of SRAM macros | 2 |

Manual macro placement is used.

| Macro | X (um) | Y (um) | Orientation |
|---|---:|---:|---|
| Instruction SRAM | 40 | 100 | N |
| Data SRAM | 510 | 100 | N |

The floorplan includes IO placement, tap-cell insertion
and power distribution network generation.

## 4. Power Distribution Network

The power and ground networks are named VPWR and VGND.

Explicit macro power hooks connect the SRAM vdd and gnd
pins to the SoC power distribution network.

Power connectivity is rechecked after the antenna ECO
and restoration of physical-only cells.

The final PDN verification checks connectivity only.
No IR-drop or electromigration signoff is claimed.

## 5. Placement

Placement consists of:

- Global placement.
- Placement-stage static timing analysis.
- Resizer-based design optimization.
- Detailed placement and legalization.
- Post-placement timing analysis.

The placement process accommodates both fixed SRAM
macros and the synthesized standard-cell logic.

## 6. Clock Tree Synthesis

Clock tree synthesis is performed for the system clock.

The timing optimization flow accounts for propagated
clock behavior during subsequent implementation stages.

Post-CTS timing analysis is performed before routing.

## 7. Routing and Timing Optimization

Routing includes:

- Global-routing design optimization.
- Global-routing timing optimization.
- Setup and hold repair.
- Heuristic antenna diode insertion.
- Diode legalization.
- Global routing and antenna repair iterations.
- Filler insertion.
- Detailed routing.
- Routing DRC and wire-length checks.

### Routing Optimization

The initial routed design achieved zero reported
detailed-routing DRC violations.

However, a subsequent antenna check on the detailed
routed geometry identified remaining antenna violations.

This demonstrated that antenna closure during global
routing did not guarantee antenna closure after
detailed routing.

The routing strategy was therefore refined using
timing optimization and heuristic diode insertion
before applying a targeted post-route antenna ECO.

The final routing configuration is preserved in:

- scripts/03_physical_design.tcl
- scripts/03_optimized_routing.tcl

## 8. Post-Route Antenna ECO

The remaining antenna violations were repaired using
a newer, separately pinned OpenROAD environment.

The ECO procedure includes:

1. Import the routed design using LEF and DEF.
2. Load the timing libraries and timing constraints.
3. Check antenna violations.
4. Remove filler cells.
5. Load the existing routing guides.
6. Configure antenna diode placement.
7. Insert antenna repair diodes.
8. Perform detailed routing.
9. Recheck antenna violations and routing DRC.
10. Save the repaired physical database.

This process is implemented in:

- scripts/05_antenna_repair.sh
- scripts/05_antenna_repair.tcl

## 9. ECO Finalization

Following antenna repair, filler and decoupling
capacitor cells are restored.

Global power and ground connections are rebuilt,
including the required standard-cell power and body
connections.

Antenna diode connectivity and placement legality
are checked.

The finalized design is then exported as DEF and
imported into the legacy OpenROAD environment to
produce a compatible OpenDB database and final
gate-level netlist.

The corresponding scripts are:

- scripts/06_finalize_eco.sh
- scripts/06_finalize_eco.tcl
- scripts/07_convert_legacy.sh
- scripts/07_convert_legacy.tcl

The finalized design has zero reported antenna net
violations and zero antenna pin violations.

## 10. Post-ECO Equivalence Gate

The finalized ECO netlist is compared against the
verified synthesis netlist using EQY.

This ensures that the physical optimization and antenna
repair operations preserve the modeled logical behavior.

All 11,486 synthesis-to-final equivalence partitions
must pass before physical signoff.

## 11. Physical Signoff

The final implementation sequence includes:

- Parasitic extraction at minimum, nominal and
  maximum RC process corners.
- Multi-corner static timing analysis.
- GDSII generation.
- Magic extraction.
- LEF-based layout-versus-schematic verification.
- Final antenna checking.
- PDN connectivity validation.
- Hierarchical DRC using SRAM abstracts.

A final automated audit verifies the logical and
physical results.

## 12. Final Results

| Metric | Result |
|---|---|
| Clock period | 20 ns |
| Target frequency | 50 MHz |
| Worst reported setup slack | +2.75 ns |
| Worst reported hold slack | +0.16 ns |
| ECO routing DRC markers | 0 |
| Hierarchical DRC markers | 0 |
| LVS errors | 0 |
| Antenna violations | 0 |
| PDN connectivity | PASS |
| Synthesis-to-final LEC | 11,486 / 11,486 PASS |

The verification scope and timing assumptions are
documented separately.

## 13. Automation

The complete flow is invoked using:

```bash
./run_flow.sh my_run
```

Each stage is implemented as a reusable script.
The master flow enforces stage ordering, verifies
artifact availability and stops on unsuccessful
verification stages.


## 14. Physical Layout Visualization

The following images were exported directly from the
Golden V5 GDSII using KLayout 0.30.14.

### Full-Chip Routing

![Full-chip routing](images/final_routing.png)

### SRAM-to-Logic Interconnect

![Macro interconnect](images/macro_interconnect.png)

### Lower-Metal Routing

![Lower-metal routing](images/routing_detail.png)

Selected metal layers are displayed for visualization.
The images do not modify the underlying GDSII geometry.


### Detailed Metal and Via Geometry

![Detailed routing geometry](images/routing_detail_closeup.png)

Magnified view of the final routed design showing
lower-metal interconnects, routing tracks, bends
and inter-layer via connections.

