# Target 200 MHz (5.0 ns period) so Vivado actively optimizes the critical path
create_clock -period 5.000 -name sys_clk [get_ports clk]