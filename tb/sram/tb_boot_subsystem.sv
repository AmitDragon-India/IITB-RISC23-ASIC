
`timescale 1ns/1ps

module tb_boot_subsystem;

    logic clk = 0;
    logic rst_n = 0;

    always #5 clk = ~clk;

    logic        boot_valid   = 0;
    logic        boot_ready;
    logic        boot_is_data = 0;
    logic [7:0]  boot_addr    = 0;
    logic [15:0] boot_wdata   = 0;
    logic        boot_finish  = 0;

    logic cpu_running;

    logic        rf_we_commit_dbg;
    logic [2:0]  rf_waddr_commit_dbg;
    logic [15:0] rf_wdata_commit_dbg;

    logic ccr_C_dbg;
    logic ccr_Z_dbg;

    risc23_subsystem dut (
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

    // Test program
    function automatic logic [15:0] instruction_word(
        input int index
    );
        case (index)
            0: instruction_word = 16'h3400;
            1: instruction_word = 16'h4680;
            2: instruction_word = 16'h3205;
            3: instruction_word = 16'h5280;
            4: instruction_word = 16'h4680;
            default: instruction_word = 16'h6000;
        endcase
    endfunction

    // Boot write transaction
    task automatic boot_write_word(
        input logic        is_data,
        input logic [7:0]  address,
        input logic [15:0] data,
        input logic        last_word
    );

        @(negedge clk);
        #1;

        boot_valid   = 1;
        boot_is_data = is_data;
        boot_addr    = address;
        boot_wdata   = data;
        boot_finish  = last_word;

        @(posedge clk);

        if (!boot_ready)
            $fatal(1, "Boot interface not ready");

        if (cpu_running)
            $fatal(1, "CPU started during memory loading");

    endtask

    // Expected register writebacks
    logic [2:0] exp_addr [0:3] =
        '{2, 3, 1, 3};

    logic [15:0] exp_data [0:3] =
        '{16'h0000, 16'hCAFE, 16'h0005, 16'h0005};

    int commit_count = 0;

    always @(posedge clk) begin

        if (!cpu_running && rf_we_commit_dbg)
            $fatal(1, "Unexpected commit before boot");

        if (cpu_running && rf_we_commit_dbg) begin

            if (commit_count >= 4)
                $fatal(1, "Unexpected extra commit");

            if (rf_waddr_commit_dbg !==
                exp_addr[commit_count] ||
                rf_wdata_commit_dbg !==
                exp_data[commit_count])
                $fatal(1, "Writeback mismatch");

            $display("WB: R%0d = %h",
                     rf_waddr_commit_dbg,
                     rf_wdata_commit_dbg);

            commit_count++;

        end
    end

    initial begin

        repeat (5) @(negedge clk);
        #1;
        rst_n = 1;

        // Initialize instruction SRAM
        for (int i = 0; i < 256; i++) begin

            boot_write_word(
                1'b0,
                i[7:0],
                instruction_word(i),
                1'b0
            );

        end

        $display("PASS: Instruction SRAM boot transfers accepted");

        // Initialize data SRAM
        for (int i = 0; i < 256; i++) begin

            boot_write_word(
                1'b1,
                i[7:0],
                (i == 0)   ? 16'hCAFE :
                (i == 255) ? 16'hBEEF : 16'h0000,
                (i == 255)
            );

        end

        @(negedge clk);
        #1;

        boot_valid  = 0;
        boot_finish = 0;

        if (dut.u_dmem.mem[255][15:0] !== 16'hBEEF)
            $fatal(1, "Final boot write failed");

        $display("PASS: Data SRAM boot writes completed");

        // Check initial prefetch
        wait (cpu_running);

        @(negedge clk);
        #4;

        if (dut.imem_rdata !== 16'h3400)
            $fatal(1, "Initial instruction prefetch failed");

        if (boot_ready)
            $fatal(1, "Boot interface still enabled");

        $display("PASS: Initial instruction prefetch");
        $display("PASS: CPU released from reset");

        // Check program execution
        wait (commit_count == 4);

        repeat (10) @(negedge clk);

        if (dut.u_dmem.mem[0][15:0] !== 16'h0005)
            $fatal(1, "Final data memory mismatch");

        $display("PASS: All expected CPU commits");
        $display("PASS: Complete subsystem boot test");

        $finish;
    end

    initial begin
        #10000;
        $fatal(1, "Boot simulation timeout");
    end

endmodule
