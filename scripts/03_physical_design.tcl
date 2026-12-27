package require openlane
source /work/scripts/03_optimized_routing.tcl

set tag $::env(GOLDEN_RUN_TAG)

if {[catch {

    prep -design /work/openlane/risc23_soc -tag $tag

    set stages {
        {synthesis run_synthesis risc23_soc.v}
        {floorplan run_floorplan risc23_soc.odb}
        {placement run_placement risc23_soc.odb}
        {cts run_cts risc23_soc.odb}
        {routing run_golden_routing risc23_soc.odb}
    }

    foreach stage_info $stages {

        lassign $stage_info stage command artifact

        puts "===== STARTING: $stage ====="

        $command

        set output \
            "$::env(RUN_DIR)/results/$stage/$artifact"

        if {![file exists $output] || [file size $output] == 0} {
            error "Missing or empty stage output: $output"
        }

        if {$stage eq "synthesis"} {

            if {[info exists ::env(GOLDEN_VERIFIED_SYNTH_TAG)] &&
                $::env(GOLDEN_VERIFIED_SYNTH_TAG) ne ""} {

                set verified_tag $::env(GOLDEN_VERIFIED_SYNTH_TAG)

                set reference "/work/openlane/risc23_soc/runs/$verified_tag/results/synthesis/risc23_soc.v"

                set proof "/work/results/lec/$verified_tag/rtl_vs_synth/verification_summary.tsv"

                if {![file exists $reference] || ![file exists $proof]} {
                    error "Verified synthesis artifacts missing"
                }

                set fh [open $proof r]
                set report [read $fh]
                close $fh

                if {[lsearch -exact [split $report "\n"] "TOTAL\t7285\t7285\tPASS"] < 0} {
                    error "RTL-to-synthesis LEC is incomplete"
                }

                if {[catch {exec cmp -s $reference $output}]} {
                    error "Synthesis differs from verified netlist"
                }

                puts "===== PRE-PD FORMAL EQUIVALENCE GATE PASSED ====="
            }
        }

        puts "===== PASSED: $stage ====="
        puts "Output: $output"
    }

} message]} {

    puts stderr "IMPLEMENTATION FAILED: $message"
    exit 1
}

puts "===== SYNTHESIS TO ROUTING COMPLETED ====="

exit 0
