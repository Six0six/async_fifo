create_clock -name wr_clk -period 10.0 [get_ports wr_clk]
create_clock -name rd_clk -period 28.0 [get_ports rd_clk]

set_clock_groups -asynchronous \
    -group [get_clocks wr_clk] \
    -group [get_clocks rd_clk]

set_input_delay  2.0 -clock wr_clk [get_ports {wr_rst_n wr_en wr_data[*]}]
set_output_delay 2.0 -clock wr_clk [get_ports {wr_full}]

set_input_delay  4.0 -clock rd_clk [get_ports {rd_rst_n rd_en}]
set_output_delay 4.0 -clock rd_clk [get_ports {rd_data[*] rd_empty}]