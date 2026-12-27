set tag $::env(GOLDEN_RUN_TAG)

set original_run "/work/openlane/risc23_soc/runs/$tag"

source "$original_run/config.tcl"

set ::env(LIB_SYNTH) \
    "$original_run/tmp/synthesis/trimmed.lib"

set ::env(LIB_SYNTH_NO_PG) \
    "$original_run/tmp/synthesis/1-trimmed.no_pg.lib"

set ::env(LIB_SYNTH_COMPLETE_NO_PG) \
    "$original_run/tmp/synthesis/1-sky130_fd_sc_hd__tt_025C_1v80.no_pg.lib"

set ::env(RUN_DIR) /replay
set ::env(TMP_DIR) /replay/tmp

set ::env(synthesis_results) /replay/results
set ::env(synthesis_reports) /replay/reports
set ::env(synthesis_tmpfiles) /replay/tmp

set ::env(synth_report_prefix) /replay/reports/1-synthesis

set ::env(SAVE_NETLIST) /replay/results/risc23_soc.v

set ::env(SYNTH_EXPLORE) 0

puts "===== GOLDEN SYNTHESIS REPLAY ====="

puts "Run tag: $tag"
puts "Strategy: $::env(SYNTH_STRATEGY)"
puts "Clock: $::env(CLOCK_PERIOD)"
puts "Library: $::env(LIB_SYNTH)"

source /replay/synth_staged.tcl
