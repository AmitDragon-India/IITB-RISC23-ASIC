puts "===== LOADING ECO DATABASE ====="

read_db /output/risc23_soc.eco_v2.odb

puts "===== RESTORING FILLERS AND DECAPS ====="

filler_placement {
    sky130_fd_sc_hd__decap_8
    sky130_fd_sc_hd__decap_6
    sky130_fd_sc_hd__decap_4
    sky130_fd_sc_hd__decap_3
    sky130_fd_sc_hd__fill_2
    sky130_fd_sc_hd__fill_1
}

puts "===== RESTORING POWER CONNECTIONS ====="

add_global_connection -net VPWR -pin_pattern {^VPWR$} -power
add_global_connection -net VPWR -pin_pattern {^VPB$} -power

add_global_connection -net VGND -pin_pattern {^VGND$} -ground
add_global_connection -net VGND -pin_pattern {^VNB$} -ground

global_connect

puts "===== ANTENNA DIODE CONNECTIVITY AUDIT ====="

set block [ord::get_db_block]

set diode_count 0
set errors 0

foreach inst [$block getInsts] {

    set master [[$inst getMaster] getName]

    if {$master ne "sky130_fd_sc_hd__diode_2"} {
        continue
    }

    incr diode_count

    foreach iterm [$inst getITerms] {

        set pin [[$iterm getMTerm] getName]
        set net [$iterm getNet]

        if {$net eq "NULL" || $net eq ""} {

            puts "ERROR: [$inst getName]/$pin unconnected"
            incr errors
            continue
        }

        set netname [$net getName]

        if {$pin in {VPWR VPB} && $netname ne "VPWR"} {
            puts "ERROR: [$inst getName]/$pin -> $netname"
            incr errors
        }

        if {$pin in {VGND VNB} && $netname ne "VGND"} {
            puts "ERROR: [$inst getName]/$pin -> $netname"
            incr errors
        }
    }
}

puts "Antenna diode instances: $diode_count"
puts "Diode connectivity errors: $errors"

if {$errors != 0} {
    error "Antenna diode connectivity audit failed"
}

puts "===== PLACEMENT CHECK ====="

check_placement -verbose

puts "===== FINAL ANTENNA CHECK ====="

check_antennas

puts "===== SAVING FINALIZED DATABASE ====="

write_db /output/risc23_soc.eco_final_v2.odb
write_def /output/risc23_soc.eco_final_v2.def

puts "===== FINALIZATION COMPLETED ====="

exit 0
