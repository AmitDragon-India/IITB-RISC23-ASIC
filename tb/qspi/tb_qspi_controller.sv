`timescale 1ns/1ps


module tb_qspi_controller;

logic clk = 0;
logic rst_n = 0;

always #5 clk = ~clk;

logic        req_valid = 0;
logic        req_ready;
logic [23:0] req_addr = 0;

logic        resp_valid;
logic        resp_ready = 0;
logic [15:0] resp_data;

logic        qspi_cs_n;
logic        qspi_sck;
logic [3:0]  qspi_dq_o;
logic [3:0]  qspi_dq_i;
logic [3:0]  qspi_dq_oe;

logic [3:0] flash_dq_oe;

qspi_controller dut (
.clk        (clk),
.rst_n      (rst_n),

.req_valid  (req_valid),
.req_ready  (req_ready),
.req_addr   (req_addr),

.resp_valid (resp_valid),
.resp_ready (resp_ready),
.resp_data  (resp_data),

.qspi_cs_n  (qspi_cs_n),
.qspi_sck   (qspi_sck),
.qspi_dq_o  (qspi_dq_o),
.qspi_dq_i  (qspi_dq_i),
.qspi_dq_oe (qspi_dq_oe)
);

qspi_flash_model flash (
.cs_n        (qspi_cs_n),
.sck         (qspi_sck),

.host_dq_o   (qspi_dq_o),
.host_dq_oe  (qspi_dq_oe),

.flash_dq_o  (qspi_dq_i),
.flash_dq_oe (flash_dq_oe)
);

task automatic read_word(
input logic [23:0] address,
input logic [15:0] expected
);

// Submit read request
@(negedge clk);

req_addr  = address;
req_valid = 1;

@(posedge clk);

if (!req_ready)
$fatal(1, "Controller not ready");

@(negedge clk);

req_valid = 0;

// Wait for response
wait (resp_valid);

@(negedge clk);

if (resp_data !== expected)
$fatal(1, "Read mismatch: got=%h expected=%h",
resp_data, expected);

if (flash.flash_addr !== address)
$fatal(1, "Flash address mismatch");

if (!qspi_cs_n || qspi_sck)
$fatal(1, "Incorrect idle bus state");

// Check response backpressure
repeat (3) begin

@(negedge clk);

if (!resp_valid ||
resp_data !== expected ||
req_ready)
$fatal(1, "Response was not held");

end

$display("PASS: Response held during backpressure");

// Accept the response
resp_ready = 1;

@(posedge clk);
@(negedge clk);

resp_ready = 0;

$display("PASS: Read addr=%h data=%h",
address, expected);

endtask

initial begin

#1;

// Initialize simulated external flash
flash.mem[18]  = 8'hA5;
flash.mem[19]  = 8'h3C;

flash.mem[256] = 8'h12;
flash.mem[257] = 8'hE7;

repeat (5) @(negedge clk);
#1;
rst_n = 1;

// First QSPI transaction
read_word(24'h000012, 16'hA53C);

// Second QSPI transaction
read_word(24'h000100, 16'h12E7);

if (flash.transactions != 2)
$fatal(1, "Wrong transaction count");

$display("PASS: All QSPI controller tests passed");

$finish;

end

initial begin

#10000;
$fatal(1, "QSPI simulation timeout");

end

endmodule
