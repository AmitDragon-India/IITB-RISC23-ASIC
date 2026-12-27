read_lef /input/tmp/merged.nom.lef

read_liberty /pdks/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib

read_liberty /work/config/lib/sram_1rw1r_32_256_8_sky130_TT_1p8V_25C.lib

read_def /input/results/routing/risc23_soc.def

read_sdc /input/tmp/17-risc23_soc.sdc

set_propagated_clock [all_clocks]

puts "===== FINAL ROUTED ANTENNA CHECK ====="

check_antennas

puts "===== ANTENNA CHECK COMPLETED ====="

exit
