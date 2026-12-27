
`timescale 1ns/1ps

module tb_sram_capture;

    logic clk = 0;
    always #10 clk = ~clk;

    logic csb0 = 1;
    logic web0 = 1;
    logic [3:0] wmask0 = 0;
    logic [7:0] addr0 = 0;
    logic [31:0] din0 = 0;
    wire  [31:0] dout0;

    logic csb1 = 1;
    logic [7:0] addr1 = 0;
    wire  [31:0] dout1;

    sram_1rw1r_32_256_8_sky130 dut (
        .clk0   (clk),
        .csb0   (csb0),
        .web0   (web0),
        .wmask0 (wmask0),
        .addr0  (addr0),
        .din0   (din0),
        .dout0  (dout0),

        .clk1   (clk),
        .csb1   (csb1),
        .addr1  (addr1),
        .dout1  (dout1)
    );


    logic [31:0] captured0, captured1;

    always @(posedge clk) begin
        captured0 <= dout0;
        captured1 <= dout1;
    end

    // Write data through Port 0
    task automatic write_word(
        input logic [7:0]  address,
        input logic [31:0] data,
        input logic [3:0]  mask
    );
        @(negedge clk);
        #1;

        csb0   = 0;
        web0   = 0;
        addr0  = address;
        din0   = data;
        wmask0 = mask;

        @(posedge clk);
        @(negedge clk);
        #1;
        csb0 = 1;
    endtask

    // Read from both ports
    task automatic check_word(
        input logic [7:0]  address,
        input logic [31:0] expected
    );
        @(negedge clk);
        #1;

        csb0  = 0;
        web0  = 1;
        addr0 = address;

        csb1  = 0;
        addr1 = address;

        @(posedge clk);
        @(negedge clk);

        // Wait for behavioral read delay
        #4;

        if (dout0 !== expected)
            $fatal(1, "Port 0 mismatch: got %h expected %h",
                   dout0, expected);

        if (dout1 !== expected)
            $fatal(1, "Port 1 mismatch: got %h expected %h",
                   dout1, expected);

        $display("PASS: addr=%h port0=%h port1=%h",
                 address, dout0, dout1);

        csb0 = 1;
        csb1 = 1;
    endtask

    initial begin

        // TEST 1: Full 32-bit write
        write_word(8'h05, 32'hA5A51234, 4'b1111);
        check_word(8'h05, 32'hA5A51234);

        // TEST 2: Lower 16-bit masked write
        write_word(8'h05, 32'h0000BEEF, 4'b0011);
        check_word(8'h05, 32'hA5A5BEEF);

        // TEST 3: Different memory address
        write_word(8'h06, 32'h00005678, 4'b1111);
        check_word(8'h06, 32'h00005678);

        // TEST 4: Verify previous address unchanged
        check_word(8'h05, 32'hA5A5BEEF);

        $display("PASS: All SRAM functional tests passed");

        // Consecutive SRAM reads
        @(negedge clk);
        #1;

        csb0 = 0;
        web0 = 1;
        addr0 = 8'h05;

        csb1 = 0;
        addr1 = 8'h05;

        @(posedge clk);
        @(negedge clk);
        #4;

        $display("Before edge: %h %h", dout0, dout1);

        addr0 = 8'h06;
        addr1 = 8'h06;

        @(posedge clk);
        #1;

        $display("Captured address 05: %h %h",
                 captured0, captured1);

        if (captured0 !== 32'hA5A5BEEF ||
            captured1 !== 32'hA5A5BEEF)
            $fatal(1, "Pipeline capture failed at address 05");

        @(posedge clk);
        #1;

        $display("Captured address 06: %h %h",
                 captured0, captured1);

        if (captured0 !== 32'h00005678 ||
            captured1 !== 32'h00005678)
            $fatal(1, "Pipeline capture failed at address 06");

        $display("PASS: Consecutive pipeline captures");

        $finish;
    end

endmodule
