
module risc23_soc (

    input  logic        clk,
    input  logic        rst_n,

    // External QSPI interface
    output logic        qspi_cs_n,
    output logic        qspi_sck,
    output logic [3:0]  qspi_dq_o,
    input  logic [3:0]  qspi_dq_i,
    output logic [3:0]  qspi_dq_oe,

    // Status outputs
    output logic        boot_done,
    output logic        cpu_running,

    // CPU debug outputs
    output logic        rf_we_commit_dbg,
    output logic [2:0]  rf_waddr_commit_dbg,
    output logic [15:0] rf_wdata_commit_dbg,
    output logic        ccr_C_dbg,
    output logic        ccr_Z_dbg
);

    // QSPI request/response interface
    logic        req_valid;
    logic        req_ready;
    logic [23:0] req_addr;

    logic        resp_valid;
    logic        resp_ready;
    logic [15:0] resp_data;

    // Boot interface
    logic        boot_valid;
    logic        boot_ready;
    logic        boot_is_data;
    logic [7:0]  boot_addr;
    logic [15:0] boot_wdata;
    logic        boot_finish;

    // QSPI controller
    qspi_controller u_qspi (
        .clk         (clk),
        .rst_n       (rst_n),

        .req_valid   (req_valid),
        .req_ready   (req_ready),
        .req_addr    (req_addr),

        .resp_valid  (resp_valid),
        .resp_ready  (resp_ready),
        .resp_data   (resp_data),

        .qspi_cs_n   (qspi_cs_n),
        .qspi_sck    (qspi_sck),
        .qspi_dq_o   (qspi_dq_o),
        .qspi_dq_i   (qspi_dq_i),
        .qspi_dq_oe  (qspi_dq_oe)
    );

    // Boot controller
    boot_controller u_boot (
        .clk          (clk),
        .rst_n        (rst_n),

        .req_valid    (req_valid),
        .req_ready    (req_ready),
        .req_addr     (req_addr),

        .resp_valid   (resp_valid),
        .resp_ready   (resp_ready),
        .resp_data    (resp_data),

        .boot_valid   (boot_valid),
        .boot_ready   (boot_ready),
        .boot_is_data (boot_is_data),
        .boot_addr    (boot_addr),
        .boot_wdata   (boot_wdata),
        .boot_finish  (boot_finish),

        .boot_done    (boot_done)
    );

    // CPU and SRAM subsystem
    risc23_subsystem u_subsystem (
        .clk                 (clk),
        .rst_n               (rst_n),

        .boot_valid          (boot_valid),
        .boot_ready          (boot_ready),
        .boot_is_data        (boot_is_data),
        .boot_addr           (boot_addr),
        .boot_wdata          (boot_wdata),
        .boot_finish         (boot_finish),

        .cpu_running         (cpu_running),

        .rf_we_commit_dbg    (rf_we_commit_dbg),
        .rf_waddr_commit_dbg (rf_waddr_commit_dbg),
        .rf_wdata_commit_dbg (rf_wdata_commit_dbg),
        .ccr_C_dbg           (ccr_C_dbg),
        .ccr_Z_dbg           (ccr_Z_dbg)
    );

endmodule
