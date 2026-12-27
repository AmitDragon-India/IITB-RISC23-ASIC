
`timescale 1ns/1ps

module tb_risc23_soc;

    logic clk = 0;
    logic rst_n = 0;

    always #5 clk = ~clk;

    // QSPI interface
    logic        qspi_cs_n;
    logic        qspi_sck;
    logic [3:0]  qspi_dq_o;
    logic [3:0]  qspi_dq_i;
    logic [3:0]  qspi_dq_oe;
    logic [3:0]  flash_dq_oe;

    // Status
    logic boot_done;
    logic cpu_running;

    // Debug interface
    logic        rf_we_commit_dbg;
    logic [2:0]  rf_waddr_commit_dbg;
    logic [15:0] rf_wdata_commit_dbg;
    logic        ccr_C_dbg;
    logic        ccr_Z_dbg;

    // Complete SoC
    risc23_soc dut (
        .clk                 (clk),
        .rst_n               (rst_n),

        .qspi_cs_n           (qspi_cs_n),
        .qspi_sck            (qspi_sck),
        .qspi_dq_o           (qspi_dq_o),
        .qspi_dq_i           (qspi_dq_i),
        .qspi_dq_oe          (qspi_dq_oe),

        .boot_done           (boot_done),
        .cpu_running         (cpu_running),

        .rf_we_commit_dbg    (rf_we_commit_dbg),
        .rf_waddr_commit_dbg (rf_waddr_commit_dbg),
        .rf_wdata_commit_dbg (rf_wdata_commit_dbg),

        .ccr_C_dbg           (ccr_C_dbg),
        .ccr_Z_dbg           (ccr_Z_dbg)
    );

    // External QSPI flash
    qspi_flash_model #(
        .MEM_BYTES (1024),
        .INIT_FILE ("mem/soc_boot_test.hex")
    ) flash (
        .cs_n        (qspi_cs_n),
        .sck         (qspi_sck),

        .host_dq_o   (qspi_dq_o),
        .host_dq_oe  (qspi_dq_oe),

        .flash_dq_o  (qspi_dq_i),
        .flash_dq_oe (flash_dq_oe)
    );

    // Boot transfer verification
    int boot_count = 0;
    int commit_count = 0;

    logic [2:0] exp_addr [0:3] =
        '{2, 3, 1, 3};

    logic [15:0] exp_data [0:3] =
        '{16'h0000, 16'hCAFE,
          16'h0005, 16'h0005};

    always @(posedge clk) begin

        if (rst_n) begin

            // Check every boot write
            if (dut.boot_valid && dut.boot_ready) begin

                if (boot_count >= 512)
                    $fatal(1, "Unexpected extra boot write");

                if (dut.boot_is_data !== boot_count[8])
                    $fatal(1, "Wrong SRAM selected");

                if (dut.boot_addr !== boot_count[7:0])
                    $fatal(1, "Wrong SRAM address");

                if (dut.boot_wdata !== {
                    flash.mem[2*boot_count],
                    flash.mem[2*boot_count+1]
                })
                    $fatal(1, "Boot data mismatch");

                boot_count++;

            end

            // CPU must remain reset until boot completes
            if (cpu_running && boot_count != 512)
                $fatal(1, "CPU started before boot completion");

            if (!cpu_running && rf_we_commit_dbg)
                $fatal(1, "Unexpected CPU commit during boot");

            // Check executed instructions
            if (cpu_running && rf_we_commit_dbg) begin

                if (commit_count >= 4)
                    $fatal(1, "Unexpected extra CPU commit");

                if (
                    rf_waddr_commit_dbg !== exp_addr[commit_count]
                    ||
                    rf_wdata_commit_dbg !== exp_data[commit_count]
                )
                    $fatal(1, "CPU writeback mismatch");

                $display("WB: R%0d = %h",
                         rf_waddr_commit_dbg,
                         rf_wdata_commit_dbg);

                commit_count++;

            end
        end
    end

    initial begin

        $display("Starting complete SoC boot test");

        repeat (5) @(negedge clk);
        #1;

        rst_n = 1;

        // Wait for automatic boot completion
        wait (boot_done);

        $display("PASS: Boot controller completed");

        wait (cpu_running);

        // Initial instruction prefetch
        @(negedge clk);
        #4;

        if (boot_count != 512)
            $fatal(1, "Incorrect boot transfer count");

        if (flash.transactions != 512)
            $fatal(1, "Incorrect QSPI transaction count");

        $display("PASS: All 512 QSPI transactions");
        $display("PASS: All 512 SRAM boot writes");

        // Verify every instruction and data word
        for (int i = 0; i < 256; i++) begin

            if (dut.u_subsystem.u_imem.mem[i][15:0]
                !== {flash.mem[2*i], flash.mem[2*i+1]})
                $fatal(1, "Instruction SRAM mismatch at %0d", i);

            if (dut.u_subsystem.u_dmem.mem[i][15:0]
                !== {flash.mem[512+2*i], flash.mem[513+2*i]})
                $fatal(1, "Data SRAM mismatch at %0d", i);

        end

        $display("PASS: Complete instruction SRAM image");
        $display("PASS: Complete data SRAM image");

        if (dut.u_subsystem.imem_rdata !== 16'h3400)
            $fatal(1, "Initial instruction prefetch failed");

        $display("PASS: Initial instruction prefetch");
        $display("PASS: CPU released from reset");
        $display("Boot completed at %0t", $time);

        // Verify execution
        wait (commit_count == 4);

        repeat (10) @(negedge clk);

        if (dut.u_subsystem.u_dmem.mem[0][15:0] !== 16'h0005)
            $fatal(1, "Final memory value mismatch");

        $display("PASS: All CPU writebacks");
        $display("PASS: CPU store and load verified");

        $display("PASS: COMPLETE SOC END-TO-END TEST");

        $finish;

    end

    // 1 millisecond simulation timeout
    initial begin

        #1_000_000;
        $fatal(1, "SoC boot timeout");

    end

endmodule
