package require openlane

set tag $::env(GOLDEN_RUN_TAG)
set signoff_tag "${tag}_signoff"

set input "/work/openlane/risc23_soc/runs/$tag"
set eco "/work/results/eco/$tag"

if {[catch {

    puts "===== INITIALIZING SIGNOFF RUN ====="

    prep -design /work/openlane/risc23_soc \
         -tag $signoff_tag

    set routing "$::env(RUN_DIR)/results/routing"

    puts "===== IMPORTING FINALIZED ECO ARTIFACTS ====="

    file copy "$eco/risc23_soc.eco_legacy.odb" \
              "$routing/risc23_soc.odb"

    file copy "$eco/risc23_soc.eco_final_v2.def" \
              "$routing/risc23_soc.def"

    file copy "$eco/risc23_soc.eco.nl.v" \
              "$routing/risc23_soc.nl.v"

    file copy "$input/tmp/17-risc23_soc.sdc" \
              "$::env(RUN_DIR)/tmp/17-risc23_soc.sdc"

    set_odb "$routing/risc23_soc.odb"
    set_def "$routing/risc23_soc.def"
    set_netlist "$routing/risc23_soc.nl.v"
    set_sdc "$::env(RUN_DIR)/tmp/17-risc23_soc.sdc"

    set ::env(CURRENT_INDEX) 26

    puts "===== ACTIVE SIGNOFF DESIGN ====="

    puts "ODB: $::env(CURRENT_ODB)"
    puts "DEF: $::env(CURRENT_DEF)"
    puts "NETLIST: $::env(CURRENT_NETLIST)"

    puts "===== PARASITIC EXTRACTION AND MULTICORNER STA ====="

    run_parasitics_sta

    puts "===== MAGIC GDSII GENERATION ====="

    run_magic

    puts "===== MAGIC SPICE EXTRACTION ====="

    set ::env(MAGIC_EXT_USE_GDS) 0

    run_magic_spice_export

    puts "===== LAYOUT VERSUS SCHEMATIC ====="

    run_lvs

    puts "===== FINAL ANTENNA VERIFICATION ====="

    run_or_antenna_check

} message options]} {

    puts stderr "SIGNOFF FAILED: $message"
    puts stderr [dict get $options -errorinfo]
    exit 1
}

puts "===== SIGNOFF COMMAND SEQUENCE COMPLETED ====="

exit 0
