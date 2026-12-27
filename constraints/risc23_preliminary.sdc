# System clock: 50 MHz
create_clock -name sys_clk \
    -period 20.000 \
    [get_ports clk]

# Clock uncertainty
set_clock_uncertainty -setup 0.200 [get_clocks sys_clk]
set_clock_uncertainty -hold  0.100 [get_clocks sys_clk]

# Clock transition
set_clock_transition 0.100 [get_clocks sys_clk]
