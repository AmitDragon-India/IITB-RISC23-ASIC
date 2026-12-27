module cpu_top #(
    parameter IM_DEPTH = 256,
    parameter IM_FILE  = "",
    parameter MEMFILE  = ""
)(
    input  logic        clk,
    input  logic        rst_n,

    output logic        rf_we_commit_dbg,
    output logic [2:0]  rf_waddr_commit_dbg,
    output logic [15:0] rf_wdata_commit_dbg
);

    // Instruction memory interface
    logic [15:0] imem_addr;
    logic [15:0] imem_rdata;

    // Data memory interface
    logic [15:0] dmem_addr;
    logic [15:0] dmem_wdata;
    logic [15:0] dmem_rdata;
    logic        dmem_rd;
    logic        dmem_wr;

    // Preserve existing testbench CCR references
    logic ccr_C_q;
    logic ccr_Z_q;

    // Processor core
    cpu_core_dual_sram u_core (
        .clk                 (clk),
        .rst_n               (rst_n),

        .imem_addr           (imem_addr),
        .imem_rdata          (imem_rdata),

        .dmem_addr           (dmem_addr),
        .dmem_wdata          (dmem_wdata),
        .dmem_rdata          (dmem_rdata),
        .dmem_rd             (dmem_rd),
        .dmem_wr             (dmem_wr),

        .rf_we_commit_dbg    (rf_we_commit_dbg),
        .rf_waddr_commit_dbg (rf_waddr_commit_dbg),
        .rf_wdata_commit_dbg (rf_wdata_commit_dbg),

        .ccr_C_dbg           (ccr_C_q),
        .ccr_Z_dbg           (ccr_Z_q)
    );


    // Synchronous instruction SRAM
    logic [31:0] imem_sram_rdata;

    sram_1rw1r_32_256_8_sky130 u_imem (
        // Port 0 disabled during CPU verification
        .clk0   (clk),
        .csb0   (1'b1),
        .web0   (1'b1),
        .wmask0 (4'b0000),
        .addr0  (8'd0),
        .din0   (32'd0),
        .dout0  (),

        // Port 1: CPU instruction fetch
        .clk1   (clk),
        .csb1   (1'b0),
        .addr1  (imem_addr[8:1]),
        .dout1  (imem_sram_rdata)
    );

    assign imem_rdata = imem_sram_rdata[15:0];

    // Simulation-only program initialization
    initial begin
        if (IM_DEPTH != 256)
            $fatal(1, "SRAM depth must be 256");

        if (IM_FILE != "")
            $readmemh(IM_FILE, u_imem.mem);
    end


    // Synchronous data SRAM
    logic [31:0] dmem_sram_rdata;

    sram_1rw1r_32_256_8_sky130 u_dmem (
        // Port 0: CPU load/store
        .clk0   (clk),
        .csb0   (~(dmem_rd | dmem_wr)),
        .web0   (~dmem_wr),
        .wmask0 (4'b0011),
        .addr0  (dmem_addr[8:1]),
        .din0   ({16'b0, dmem_wdata}),
        .dout0  (dmem_sram_rdata),

        // Port 1: Disabled
        .clk1   (clk),
        .csb1   (1'b1),
        .addr1  (8'd0),
        .dout1  ()
    );

    assign dmem_rdata = dmem_sram_rdata[15:0];

    // Simulation-only initialization
    initial begin
        if (MEMFILE != "")
            $readmemh(MEMFILE, u_dmem.mem);
    end

endmodule
