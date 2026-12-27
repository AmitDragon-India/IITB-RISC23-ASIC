puts "===== LOADING FINAL DESIGN DATABASE ====="

read_db /input/results/routing/risc23_soc.odb

puts "===== VPWR CONNECTIVITY ====="

set_pdnsim_net_voltage -net VPWR -voltage 1.8
check_power_grid -net VPWR

puts "===== VGND CONNECTIVITY ====="

set_pdnsim_net_voltage -net VGND -voltage 0.0
check_power_grid -net VGND

puts "===== PDN CONNECTIVITY CHECK COMPLETED ====="

exit 0
