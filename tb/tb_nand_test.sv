`timescale 1ns/1ps
// R0 is a read-only alias of the current instruction PC; writes to R0 are ignored.
// ============================================================================
// tb_nand_test.sv
//
// Drives cpu_top with nand_test.mem (24-instr NAND-family test program) and
// checks every WB register commit against a golden, program-order expected
// sequence. Also checks final CCR flags via a hierarchical reference into
// the DUT (simulation-only, not synthesizable, that's fine for a TB).
//
// NOTE: instr_mem.sv currently ignores its IM_FILE parameter and hardcodes
// "prog2_load_use.mem" in $readmemh. Until that's fixed, this TB will not
// actually load nand_test.mem -- either patch instr_mem.sv to use IM_FILE,
// or temporarily rename nand_test.mem to prog2_load_use.mem for this run.
// ============================================================================

module tb_nand_test;

  logic clk;
  logic rst_n;

  logic        rf_we_commit_dbg;
  logic [2:0]  rf_waddr_commit_dbg;
  logic [15:0] rf_wdata_commit_dbg;

  // 100 MHz clock
  initial clk = 1'b0;
  always #5 clk = ~clk;

  cpu_top #(
    .IM_DEPTH(256),
    .IM_FILE ("nand_test.mem"),
	 .MEMFILE ("dmem_init.mem")
  ) dut (
    .clk  (clk),
    .rst_n(rst_n),

    .rf_we_commit_dbg    (rf_we_commit_dbg),
    .rf_waddr_commit_dbg (rf_waddr_commit_dbg),
    .rf_wdata_commit_dbg (rf_wdata_commit_dbg)
  );

  // Reset
  initial begin
    rst_n = 1'b0;
    repeat (5) @(posedge clk);
    rst_n = 1'b1;
  end

  // --------------------------------------------------------------------
  // Golden expected commit sequence (program order), from nand_test.mem.
  // Instructions [08],[09],[22],[23] (the predicate-FALSE NAND ops) are
  // deliberately absent here -- they must NOT commit at all. Any commit
  // that shows up beyond N_EXPECT, or any mismatch below, is a bug.
  // --------------------------------------------------------------------
  localparam int N_EXPECT = 20;

  logic [2:0]  exp_waddr [0:N_EXPECT-1] = '{
    1,2,3,4,5,6,5,7,1,1,1,1,1,1,1,1,1,3,4,5
  };
  logic [15:0] exp_wdata [0:N_EXPECT-1] = '{
    16'h00ff, 16'h000f, 16'hfff0, 16'hff0f, 16'h0000,
    16'hfff0, 16'h0000, 16'hff0f, 16'h01ff, 16'h03fe,
    16'h07fc, 16'h0ff8, 16'h1ff0, 16'h3fe0, 16'h7fc0,
    16'hff80, 16'hff00, 16'hffff, 16'h00ff, 16'h0000
  };
  // Expected final CCR: C=0, Z=1 (see comment block above)
  localparam logic EXP_CCR_C = 1'b0;
  localparam logic EXP_CCR_Z = 1'b1;

  int commit_idx;
  bit fail;

  initial begin
    commit_idx = 0;
    fail       = 0;
  end

  always @(posedge clk) begin
    if (rst_n && rf_we_commit_dbg) begin
      $display("[%0t] WB: R%0d <= 0x%04h", $time, rf_waddr_commit_dbg, rf_wdata_commit_dbg);

      if (commit_idx >= N_EXPECT) begin
        // We've already seen all 20 legitimate commits -- anything more
        // means a predicate-FALSE NAND instruction wrongly wrote back
        // (predication-gating bug), or some other extra/spurious write.
        $error("[%0t] UNEXPECTED EXTRA COMMIT #%0d: R%0d <= 0x%04h (expected only %0d commits total)",
               $time, commit_idx, rf_waddr_commit_dbg, rf_wdata_commit_dbg, N_EXPECT);
        fail = 1;
      end
      else begin
        if (rf_waddr_commit_dbg !== exp_waddr[commit_idx]) begin
          $error("[%0t] commit #%0d: waddr mismatch. got R%0d, expected R%0d",
                 $time, commit_idx, rf_waddr_commit_dbg, exp_waddr[commit_idx]);
          fail = 1;
        end
        if (rf_wdata_commit_dbg !== exp_wdata[commit_idx]) begin
          $error("[%0t] commit #%0d: wdata mismatch on R%0d. got 0x%04h, expected 0x%04h",
                 $time, commit_idx, rf_waddr_commit_dbg, rf_wdata_commit_dbg, exp_wdata[commit_idx]);
          fail = 1;
        end
      end

      commit_idx = commit_idx + 1;
    end
  end

  // --------------------------------------------------------------------
  // Stop condition / timeout
  // --------------------------------------------------------------------
  initial begin
    repeat (5000) begin
      @(posedge clk);
      if (rst_n && commit_idx >= N_EXPECT) begin
        // Give it a few extra cycles to make sure no spurious extra
        // commit (predication-gating bug) shows up right after.
        repeat (10) @(posedge clk);

        // Check final CCR flags (hierarchical ref into DUT, sim-only)
        if (dut.ccr_C_q !== EXP_CCR_C) begin
          $error("Final CCR.C mismatch: got %0b, expected %0b", dut.ccr_C_q, EXP_CCR_C);
          fail = 1;
        end
        if (dut.ccr_Z_q !== EXP_CCR_Z) begin
          $error("Final CCR.Z mismatch: got %0b, expected %0b", dut.ccr_Z_q, EXP_CCR_Z);
          fail = 1;
        end

        if (fail) $display("[%0t] FAIL: NAND-family test failed (see errors above)", $time);
        else      $display("[%0t] PASS: all %0d commits and final CCR matched golden model", $time, N_EXPECT);

        $stop;
      end
    end

    $error("TIMEOUT: did not observe %0d expected commits (saw %0d)", N_EXPECT, commit_idx);
    $stop;
  end

endmodule
