
puts "===== LOADING LEF AND LIBERTY ====="

read_lef /input/tmp/merged.nom.lef

read_liberty /pdks/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib

read_liberty /sramlib/sram_1rw1r_32_256_8_sky130_TT_1p8V_25C.lib

puts "===== LOADING ROUTED DESIGN ====="

read_def /input/results/routing/risc23_soc.def
read_sdc /input/tmp/17-risc23_soc.sdc

set_propagated_clock [all_clocks]

set_routing_layers -signal met1-met5 -clock met1-met5
set_global_routing_layer_adjustment * 0.3
set_macro_extension 0

puts "===== ANTENNA CHECK BEFORE ECO ====="

check_antennas

puts "===== REMOVING FILLERS ====="

remove_fillers

puts "===== LOADING ORIGINAL ROUTING GUIDES ====="

read_guides /input/tmp/routing/21-global.guide

set_placement_padding \
    -masters sky130_fd_sc_hd__diode_2 \
    -left 2

puts "===== STARTING ANTENNA ECO ====="

set inserted [repair_antennas sky130_fd_sc_hd__diode_2 \
    -iterations 1 \
    -ratio_margin 0 \
    -diode_only \
    -skip_detailed_route]

puts "DIODES INSERTED: $inserted"

puts "===== POST-ECO DETAILED ROUTING ====="

detailed_route \
    -output_drc /output/eco_v2.drc

puts "===== ANTENNA CHECK AFTER ECO ====="

check_antennas

puts "===== SAVING CHECKPOINT ====="

write_db /output/risc23_soc.eco_v2.odb
write_def /output/risc23_soc.eco_v2.def

puts "===== ECO COMPLETED ====="

exit
