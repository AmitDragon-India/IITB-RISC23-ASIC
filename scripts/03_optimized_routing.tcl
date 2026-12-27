proc run_golden_routing {} {

    puts "===== V6 ROUTING TIMING OPTIMIZATION ====="

    set ::env(GLB_RESIZER_DESIGN_OPTIMIZATIONS) 1
    set ::env(GLB_RESIZER_TIMING_OPTIMIZATIONS) 1
    set ::env(GLB_RESIZER_HOLD_SLACK_MARGIN) 0.15
    set ::env(GLB_RESIZER_ALLOW_SETUP_VIOS) 0

    run_resizer_design_routing
    run_resizer_timing_routing

    puts "===== POST-RESIZER CHECKPOINT ====="

    puts "CURRENT_INDEX: $::env(CURRENT_INDEX)"
    puts "CURRENT_ODB: $::env(CURRENT_ODB)"

    puts [exec sha256sum $::env(CURRENT_ODB)]

    puts "===== V13 ANTENNA OPTIMIZATION ====="

    # Prevent run_routing from repeating the resizer stages.
    set ::env(GLB_RESIZER_DESIGN_OPTIMIZATIONS) 0
    set ::env(GLB_RESIZER_TIMING_OPTIMIZATIONS) 0

    set ::env(RUN_HEURISTIC_DIODE_INSERTION) 1
    set ::env(HEURISTIC_ANTENNA_THRESHOLD) 500
    set ::env(HEURISTIC_ANTENNA_INSERTION_MODE) source

    set ::env(GRT_REPAIR_ANTENNAS) 1
    set ::env(GRT_ANT_MARGIN) 70
    set ::env(GRT_ANT_ITERS) 15
    set ::env(GRT_ALLOW_CONGESTION) 0

    run_routing

    puts "===== OPTIMIZED ROUTING COMPLETED ====="
}
