
`timescale 1ns/1ps

module tb_dual_sram_ordering;

    logic clk = 0;
    logic rst_n = 0;

    always #5 clk = ~clk;

    logic        rf_we_commit_dbg;
    logic [2:0]  rf_waddr_commit_dbg;
    logic [15:0] rf_wdata_commit_dbg;

    cpu_top #(
        .IM_DEPTH (256),
        .IM_FILE  ("sram_ordering_test.mem"),
        .MEMFILE  ("dmem_init.mem")
    ) dut (
        .clk                 (clk),
        .rst_n               (rst_n),
        .rf_we_commit_dbg    (rf_we_commit_dbg),
        .rf_waddr_commit_dbg (rf_waddr_commit_dbg),
        .rf_wdata_commit_dbg (rf_wdata_commit_dbg)
    );

    logic [2:0] exp_addr [0:5] =
        '{1, 2, 3, 1, 3, 3};

    logic [15:0] exp_data [0:5] =
        '{16'd5, 16'd0, 16'd5,
          16'd9, 16'd9, 16'd9};

    int commit_count = 0;
    int store_count = 0;

    always @(posedge clk) begin

        if (!rst_n) begin
            commit_count = 0;
            store_count = 0;

            if (dut.dmem_wr)
                $fatal(1, "Write request during reset");
        end

        else begin

            // Check register writebacks
            if (rf_we_commit_dbg) begin

                if (commit_count >= 6)
                    $fatal(1, "Unexpected commit");

                if (rf_waddr_commit_dbg !==
                    exp_addr[commit_count] ||
                    rf_wdata_commit_dbg !==
                    exp_data[commit_count])
                    $fatal(1, "Commit mismatch");

                $display("WB: R%0d = %h",
                         rf_waddr_commit_dbg,
                         rf_wdata_commit_dbg);

                commit_count++;
            end

            // Check SRAM write requests
            if (dut.dmem_wr) begin

                if (store_count >= 3)
                    $fatal(1, "Unexpected store");

                if (dut.dmem_addr !== 16'h0000)
                    $fatal(1, "Wrong store address");

                if (dut.dmem_wdata !==
                    ((store_count < 2) ?
                        16'd5 : 16'd9))
                    $fatal(1, "Wrong store data");

                $display("STORE: addr=%h data=%h",
                         dut.dmem_addr,
                         dut.dmem_wdata);

                store_count++;
            end
        end
    end

    task automatic run_program;

        // Allow SRAM prefetch during reset
        repeat (5) @(negedge clk);
        #1;
        rst_n = 1;

        wait (commit_count == 6);

        // Ensure no unexpected extra operations
        repeat (5) @(negedge clk);
        #1;

        if (store_count != 3)
            $fatal(1, "Wrong number of stores");

        if (dut.u_dmem.mem[0][15:0] !== 16'd9)
            $fatal(1, "Final memory value mismatch");

        $display("PASS: Memory ordering verified");

    endtask

    initial begin

        run_program();

        // Reset while processor is executing NOPs
        rst_n = 0;

        repeat (3) @(negedge clk);
        #1;

        // SRAM must retain its contents
        if (dut.u_dmem.mem[0][15:0] !== 16'd9)
            $fatal(1, "SRAM contents lost during reset");

        $display("PASS: SRAM reset retention");

        // Restart execution
        run_program();

        $display("PASS: Processor restart verified");

        $finish;
    end

    initial begin
        #5000;
        $fatal(1, "Simulation timeout");
    end

endmodule
