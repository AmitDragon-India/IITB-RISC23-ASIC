`timescale 1ns/1ps
// R0 is a read-only alias of the current instruction PC; writes to R0 are ignored.
// ============================================================================
// tb_branch_test.sv
//
// Drives cpu_top with branch_test.mem to confirm the branch/jump-redirect
// flush path of the NOP-bubble fix (bug #2). The program:
//   - establishes CCR.C = 1 before an unconditional JAL
//   - JAL jumps over 3 decoy instructions (must never commit)
//   - the FIRST instruction at the jump target is a C-predicated NDC
//
// If the redirect-flush bubble still corrupts CCR (the branch-path half of
// bug #2), the NDC will wrongly see C=0 and skip -- it simply won't appear
// in the commit sequence, and R3 will never be written. If it's fixed, R3
// gets written with the correct NAND result right on schedule.
//
// Same instr_mem caveat as before: instr_mem.sv must actually honor
// IM_FILE for this to load branch_test.mem instead of whatever's hardcoded.
// ============================================================================

module tb_branch_test;

  logic clk;
  logic rst_n;

  logic        rf_we_commit_dbg;
  logic [2:0]  rf_waddr_commit_dbg;
  logic [15:0] rf_wdata_commit_dbg;

  initial clk = 1'b0;
  always #5 clk = ~clk;

  cpu_top #(
    .IM_DEPTH(256),
    .IM_FILE ("branch_test.mem"),
	 .MEMFILE ("dmem_init.mem")
  ) dut (
    .clk  (clk),
    .rst_n(rst_n),

    .rf_we_commit_dbg    (rf_we_commit_dbg),
    .rf_waddr_commit_dbg (rf_waddr_commit_dbg),
    .rf_wdata_commit_dbg (rf_wdata_commit_dbg)
  );

  initial begin
    rst_n = 1'b0;
    repeat (5) @(posedge clk);
    rst_n = 1'b1;
  end

  // --------------------------------------------------------------------
  // Golden expected commit sequence (program order, control flow taken).
  // Indices [04],[05],[06] (the decoys) are deliberately absent -- if any
  // of them show up as an extra commit, the flush mechanism itself is
  // broken. If [07] (R3) is missing/replaced by [08] shifting into its
  // slot, the C-predicated NDC wrongly skipped -- that's the specific
  // signature of bug #2's branch-path.
  // --------------------------------------------------------------------
  localparam int N_EXPECT = 6;

  logic [2:0]  exp_waddr [0:N_EXPECT-1] = '{1, 2, 4, 5, 3, 6};
  logic [15:0] exp_wdata [0:N_EXPECT-1] = '{
    16'hffff, 16'hfffe, 16'h00f0, 16'h0008, 16'hff0f, 16'h0000
  };
  // Purely a general sanity check -- NOT the primary signal for bug #2
  // (by the time this is sampled, the last instruction has already
  // overwritten the flags regardless of what happened earlier).
  localparam logic EXP_CCR_C = 1'b1;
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
        $error("[%0t] UNEXPECTED EXTRA COMMIT #%0d: R%0d <= 0x%04h (decoy leaked through, or something else wrote back)",
               $time, commit_idx, rf_waddr_commit_dbg, rf_wdata_commit_dbg);
        fail = 1;
      end
      else begin
        if (rf_waddr_commit_dbg !== exp_waddr[commit_idx]) begin
          $error("[%0t] commit #%0d: waddr mismatch. got R%0d, expected R%0d  (if this is R6 instead of R3, the C-predicated NDC at the jump target wrongly SKIPPED -- CCR was corrupted by the redirect-flush bubble)",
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

  initial begin
    repeat (5000) begin
      @(posedge clk);
      if (rst_n && commit_idx >= N_EXPECT) begin
        repeat (10) @(posedge clk);  // watch for a late/extra decoy commit

        if (dut.ccr_C_q !== EXP_CCR_C) begin
          $error("Final CCR.C mismatch: got %0b, expected %0b", dut.ccr_C_q, EXP_CCR_C);
          fail = 1;
        end
        if (dut.ccr_Z_q !== EXP_CCR_Z) begin
          $error("Final CCR.Z mismatch: got %0b, expected %0b", dut.ccr_Z_q, EXP_CCR_Z);
          fail = 1;
        end

        if (fail) $display("[%0t] FAIL: branch-redirect test failed (see errors above)", $time);
        else      $display("[%0t] PASS: redirect flush correctly squashed decoys and preserved CCR across the jump", $time);

        $stop;
      end
    end

    $error("TIMEOUT: did not observe %0d expected commits (saw %0d) -- if this stops right after R5 (link reg), the NDC at the jump target never executed at all", N_EXPECT, commit_idx);
    $stop;
  end

endmodule
