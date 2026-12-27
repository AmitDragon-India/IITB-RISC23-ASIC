
module risc23_subsystem (

    input  logic        clk,
    input  logic        rst_n,

    // Boot interface
    input  logic        boot_valid,
    output logic        boot_ready,
    input  logic        boot_is_data,
    input  logic [7:0]  boot_addr,
    input  logic [15:0] boot_wdata,
    input  logic        boot_finish,

    output logic        cpu_running,

    // Debug interface
    output logic        rf_we_commit_dbg,
    output logic [2:0]  rf_waddr_commit_dbg,
    output logic [15:0] rf_wdata_commit_dbg,
    output logic        ccr_C_dbg,
    output logic        ccr_Z_dbg
);

    // CPU memory interfaces
    logic [15:0] imem_addr;
    logic [15:0] imem_rdata;

    logic [15:0] dmem_addr;
    logic [15:0] dmem_wdata;
    logic [15:0] dmem_rdata;
    logic        dmem_rd;
    logic        dmem_wr;

    // Boot control
    logic boot_loaded;
    logic boot_write;
    logic boot_imem_wr;
    logic boot_dmem_wr;

    assign boot_ready = rst_n && !boot_loaded;
    assign boot_write = boot_valid && boot_ready;

    assign boot_imem_wr = boot_write && !boot_is_data;
    assign boot_dmem_wr = boot_write &&  boot_is_data;

    // Boot completion and instruction prefetch
    always_ff @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin
            boot_loaded <= 1'b0;
            cpu_running <= 1'b0;
        end

        else begin

            if (boot_ready && boot_finish)
                boot_loaded <= 1'b1;

            if (boot_loaded)
                cpu_running <= 1'b1;

        end
    end

    // Processor core
    cpu_core_dual_sram u_core (
        .clk                 (clk),
        .rst_n               (cpu_running),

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

        .ccr_C_dbg           (ccr_C_dbg),
        .ccr_Z_dbg           (ccr_Z_dbg)
    );

    // -----------------------------------------
    // Instruction SRAM
    // Port 0: Boot writes
    // Port 1: CPU fetch
    // -----------------------------------------

    logic [31:0] imem_sram_rdata;

    sram_1rw1r_32_256_8_sky130 u_imem (
        .clk0   (clk),
        .csb0   (~boot_imem_wr),
        .web0   (1'b0),
        .wmask0 (4'b0011),
        .addr0  (boot_addr),
        .din0   ({16'b0, boot_wdata}),
        .dout0  (),

        .clk1   (clk),
        .csb1   (~(rst_n && boot_loaded)),
        .addr1  (imem_addr[8:1]),
        .dout1  (imem_sram_rdata)
    );

    assign imem_rdata = imem_sram_rdata[15:0];

    // -----------------------------------------
    // Data SRAM request multiplexer
    // -----------------------------------------

    logic        ds_rd;
    logic        ds_wr;
    logic [7:0]  ds_addr;
    logic [15:0] ds_wdata;

    always_comb begin

        ds_rd    = 1'b0;
        ds_wr    = 1'b0;
        ds_addr  = 8'd0;
        ds_wdata = 16'd0;

        if (boot_ready) begin

            ds_wr    = boot_dmem_wr;
            ds_addr  = boot_addr;
            ds_wdata = boot_wdata;

        end

        else if (cpu_running && rst_n) begin

            ds_rd    = dmem_rd;
            ds_wr    = dmem_wr;
            ds_addr  = dmem_addr[8:1];
            ds_wdata = dmem_wdata;

        end
    end

    // -----------------------------------------
    // Data SRAM
    // -----------------------------------------

    logic [31:0] dmem_sram_rdata;

    sram_1rw1r_32_256_8_sky130 u_dmem (
        .clk0   (clk),
        .csb0   (~(ds_rd | ds_wr)),
        .web0   (~ds_wr),
        .wmask0 (4'b0011),
        .addr0  (ds_addr),
        .din0   ({16'b0, ds_wdata}),
        .dout0  (dmem_sram_rdata),

        .clk1   (clk),
        .csb1   (1'b1),
        .addr1  (8'd0),
        .dout1  ()
    );

    assign dmem_rdata = dmem_sram_rdata[15:0];

endmodule
