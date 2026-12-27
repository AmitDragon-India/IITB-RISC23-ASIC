puts "===== LOADING TECHNOLOGY AND MACRO LEF ====="

read_lef /input/tmp/merged.nom.lef

puts "===== IMPORTING FINALIZED ECO DEF ====="

read_def /output/risc23_soc.eco_final_v2.def

puts "===== LEGACY OPENROAD ANTENNA CHECK ====="

check_antennas

puts "===== EXPORTING LEGACY DATABASE ====="

write_db /output/risc23_soc.eco_legacy.odb

puts "===== EXPORTING FINAL NETLIST ====="

write_verilog /output/risc23_soc.eco.nl.v

puts "===== LEGACY CONVERSION COMPLETED ====="

exit 0
