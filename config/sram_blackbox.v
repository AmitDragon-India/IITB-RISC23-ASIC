(* blackbox *)
module sram_1rw1r_32_256_8_sky130 (

    // Port 0: Read/write
    input         clk0,
    input         csb0,
    input         web0,
    input  [3:0]  wmask0,
    input  [7:0]  addr0,
    input  [31:0] din0,
    output [31:0] dout0,

    // Port 1: Read-only
    input         clk1,
    input         csb1,
    input  [7:0]  addr1,
    output [31:0] dout1

);

endmodule
