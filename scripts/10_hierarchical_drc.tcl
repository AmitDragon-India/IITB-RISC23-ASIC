if {[catch {

    drc off

    set sram sram_1rw1r_32_256_8_sky130

    path search +/pdks/sky130A/libs.ref/sky130_fd_sc_hd/maglef
    path search +/work/reference/historical_sram/maglef

    puts "===== PRELOADING HISTORICAL SRAM ABSTRACT ====="

    load $sram

    set original_children [cellname list children $sram]

    if {[llength $original_children] != 0} {
        error "Expected SRAM abstract without child cells"
    }

    load __drc_import__

    puts "===== IMPORTING FINAL GDSII ====="

    gds noduplicates yes

    gds read /input/results/signoff/risc23_soc.gds

    load risc23_soc

    puts "===== HIERARCHY VERIFICATION ====="

    set top_children [cellname list children risc23_soc]
    set sram_children [cellname list children $sram]

    puts "Top-level child definitions: [llength $top_children]"
    puts "SRAM child definitions: [llength $sram_children]"

    if {[lsearch -exact $top_children $sram] < 0} {
        error "SRAM macro missing from top-level hierarchy"
    }

    if {[llength $sram_children] != 0} {
        error "SRAM abstract was not preserved"
    }

    puts "===== FULL-DIE CHECKING AREA ====="

    box values -5um -5um 965um 645um

    box

    drc style drc(full)

    drc on
    drc check
    drc catchup

    puts "===== HIERARCHICAL GDS DRC RESULTS ====="

    set violations [drc listall why]

    set total 0

    foreach {rule rectangles} $violations {

        set count [llength $rectangles]

        puts "$rule : $count"

        incr total $count
    }

    puts "TOTAL DRC MARKERS: $total"

    if {$total != 0} {
        error "Hierarchical DRC contains violations"
    }

} message options]} {

    puts stderr "DRC FAILED: $message"
    puts stderr [dict get $options -errorinfo]
    exit 1
}

puts "===== DRC COMPLETED ====="

exit 0
