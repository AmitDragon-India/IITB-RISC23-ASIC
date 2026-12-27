# System clock: 50 MHz
create_clock -name sys_clk \
    -period 20.000 \
    [get_ports clk]

# Clock uncertainty
set_clock_uncertainty -setup 0.200 [get_clocks sys_clk]
set_clock_uncertainty -hold  0.100 [get_clocks sys_clk]

# Clock transition
set_clock_transition 0.100 [get_clocks sys_clk]

# Preliminary QSPI input timing budget
set_input_delay -clock sys_clk -max 10.0 \
    [get_ports {qspi_dq_i[*]}]

set_input_delay -clock sys_clk -min 0.0 \
    [get_ports {qspi_dq_i[*]}]

# External reset release assumption:
# Deasserted relative to the falling system clock edge.
set_input_delay -clock sys_clk -clock_fall -max 2.0 \
    [get_ports rst_n]

set_input_delay -clock sys_clk -clock_fall -min 0.5 \
    [get_ports rst_n]

# Input slew assumptions
set_input_transition 0.2 \
    [get_ports {qspi_dq_i[*] rst_n}]

# Preliminary output timing budgets
set_output_delay -clock sys_clk -max 5.0 \
    [all_outputs]

set_output_delay -clock sys_clk -min -0.5 \
    [all_outputs]

# Assumed external output load in pF
set_load 0.05 [all_outputs]

