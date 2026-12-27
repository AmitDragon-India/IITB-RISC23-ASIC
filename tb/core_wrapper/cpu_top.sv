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
    cpu_core u_core (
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

    // Instruction memory
    instr_mem #(
        .DEPTH   (IM_DEPTH),
        .IM_FILE (IM_FILE)
    ) u_imem (
        .pc_byte (imem_addr),
        .instr   (imem_rdata)
    );

    // Data memory
    data_memory #(
        .DEPTH   (IM_DEPTH),
        .MEMFILE (MEMFILE)
    ) u_dmem (
        .clk     (clk),
        .mem_rd  (dmem_rd),
        .mem_wr  (dmem_wr),
        .addr    (dmem_addr),
        .wdata   (dmem_wdata),
        .rdata   (dmem_rdata)
    );

endmodule
