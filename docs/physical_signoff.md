# Physical Signoff and Timing Verification

## 1. Timing Constraints

The system is constrained to operate at 50 MHz using
a 20 ns clock period.

The timing constraints are defined in:

constraints/risc23_soc.sdc

| Constraint | Value |
|---|---:|
| System clock period | 20.000 ns |
| Setup clock uncertainty | 0.200 ns |
| Hold clock uncertainty | 0.100 ns |
| Clock transition | 0.100 ns |
| QSPI input maximum delay | 10.000 ns |
| QSPI input minimum delay | 0.000 ns |
| Reset maximum input delay | 2.000 ns |
| Reset minimum input delay | 0.500 ns |
| Input transition | 0.200 ns |
| Output maximum delay | 5.000 ns |
| Output minimum delay | -0.500 ns |
| External output load | 0.050 pF |

Reset deassertion is constrained relative to the
falling edge of the system clock.

The external interface timing budgets are preliminary
system-level assumptions rather than measured
board-level timing specifications.

## 2. SRAM Liberty Model Corrections

The original SRAM Liberty model contained interface
definitions that were inconsistent with the RTL
and physical macro interfaces.

The following corrections were applied:

| Interface | Original | Corrected |
|---|---|---|
| Data bus | [0:31] | [31:0] |
| Address bus | [0:7] | [7:0] |
| Write-mask bus | [0:3] | [3:0] |
| Port 1 write mask | Present | Removed |

Port 1 is read-only and therefore does not have a
write-mask interface.

The corrected model is stored in config/lib/.

These modifications correct interface consistency.
They do not constitute fresh SRAM characterization.

## 3. Static Timing Analysis

Timing analysis is performed throughout implementation:

- Post-synthesis STA.
- Global-placement STA.
- Detailed-placement STA.
- Post-CTS STA.
- Routing-stage STA.
- Post-route extracted-parasitic STA.

The final physical design is analyzed using extracted
parasitics and the applicable timing libraries.

## 4. Parasitic Extraction

OpenRCX is used to extract post-route parasitics.

Extraction is performed for:

- Minimum RC process corner.
- Nominal RC process corner.
- Maximum RC process corner.

The flow generates SPEF and associated timing views.

Multi-corner timing analysis uses the configured
standard-cell timing libraries and extracted RC corners.

The SRAM timing model supplied to the flow is the
corrected TT Liberty model.

Independent SRAM timing characterization across all
process, voltage and temperature corners is not claimed.

## 5. Final Timing Results

Reference implementation: golden_v5.

| Analysis | Setup slack (ns) | Hold slack (ns) | WNS | TNS |
|---|---:|---:|---:|---:|
| RC minimum | +3.37 | +0.16 | 0.00 | 0.00 |
| RC maximum | +2.75 | +0.16 | 0.00 | 0.00 |
| RC nominal | +3.20 | +0.16 | 0.00 | 0.00 |
| TT | +5.46 | +0.31 | 0.00 | 0.00 |

The reported setup and hold slacks are positive for
all listed analyses.

The design satisfies the configured 20 ns timing
constraint under these analysis conditions.

The values are reported at the numerical precision
of the original timing reports.

An independently determined maximum clock frequency
is not claimed.

## 6. Antenna Verification

The initial physical implementation contained
post-route antenna violations.

The routing strategy was refined using heuristic
diode insertion and antenna-aware routing.

Remaining violations were repaired using a targeted
post-route antenna ECO.

The final checks reported:

- Antenna net violations: 0.
- Antenna pin violations: 0.
- Antenna diode connectivity errors: 0.

The antenna-repaired design was independently checked
in both the newer and legacy OpenROAD environments.

## 7. Routing DRC

Detailed routing and subsequent ECO routing were
checked for routing design-rule violations.

Final ECO routing DRC markers: 0.

Routing DRC is distinct from full hierarchical
GDSII design-rule verification.

## 8. Hierarchical DRC

Magic is used for hierarchical physical verification.

Historical SRAM abstract views are loaded to support
verification of the top-level implementation and
macro integration.

The final hierarchical DRC result reports zero markers.

This verification uses SRAM abstract views and
does not independently certify all internal SRAM
transistor-level geometry.

## 9. Layout Versus Schematic

The final implementation is verified using LEF-based
Magic extraction and LVS.

The final LVS report states that no net, device,
pin or property mismatches were reported.

Total LVS errors: 0.

The LVS result applies to the configured extraction
methodology and abstracted macro representation.

## 10. PDN Connectivity

The power distribution network is checked after the
ECO and restoration of filler and decap cells.

| Power net | Connectivity |
|---|---|
| VPWR | PASS |
| VGND | PASS |

This is a connectivity check.

IR-drop analysis, electromigration analysis and
dynamic power integrity signoff are outside the
verified scope of this project.

## 11. Final Verification Summary

| Check | Result |
|---|---|
| Setup timing | PASS |
| Hold timing | PASS |
| Routing DRC | 0 reported final ECO markers |
| Hierarchical DRC | 0 reported markers |
| LVS | 0 errors |
| Antenna | 0 violations |
| PDN connectivity | PASS |
| Post-ECO equivalence | 11486 / 11486 PASS |

The final result is a verified RTL-to-GDSII
implementation within the documented timing,
logical abstraction and physical verification scope.

