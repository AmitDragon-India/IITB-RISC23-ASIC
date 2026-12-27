`timescale 1ns/1ps
// ============================================================================
// tb_branches_test.sv
//
// Drives cpu_top with branches_test.mem: BEQ/BLT/BLE, each taken and
// not-taken, plus one CCR-preservation check (adc, predicated on C) sitting
// as the very first instruction at a taken-branch landing point -- confirms
// the redirect-flush-bubble fix holds on the is_branch path, not just JAL.
//
// R5=0xFFFF is established via "aca r5,r5,r5" (X + ~X = -1), which is
// deliberately position-independent -- it doesn't rely on R0 (now a
// read-only PC alias) reading as any particular value, unlike an
// "adi r5,r0,-1" would.
//
// Taken cases: a decoy sits between the branch and its landing label and
// must never commit. Not-taken cases: target a POISON label reachable only
// if the branch wrongly fires; the program ends in an infinite self-loop
// (jri to its own address) so nothing further ever commits once done.
//
// BLE's taken case deliberately uses EQUAL operands (5<=5) -- the one case
// where BLE and BLT diverge, catching a BLE implemented as a copy of BLT.
// ============================================================================

module tb_branches_test;

  logic clk;
  logic rst_n;

  logic        rf_we_commit_dbg;
  logic [2:0]  rf_waddr_commit_dbg;
  logic [15:0] rf_wdata_commit_dbg;

  initial clk = 1'b0;
  always #5 clk = ~clk;

  cpu_top #(
    .IM_DEPTH(256),
    .IM_FILE ("branches_test.mem")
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
  // --------------------------------------------------------------------
  localparam int N_EXPECT = 13;

  logic [2:0]  exp_waddr [0:N_EXPECT-1] = '{1,2,3,4,5,6,7,7,7,7,7,7,6};
  logic [15:0] exp_wdata [0:N_EXPECT-1] = '{
    16'h0005, 16'h0005, 16'h0003, 16'h0009, 16'hffff, 16'hfffe,
    16'h000a, 16'h0102, 16'h0104, 16'h0105, 16'h0107, 16'h0108, 16'h002c
  };
  localparam logic EXP_CCR_C = 1'b0;
  localparam logic EXP_CCR_Z = 1'b0;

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
        $error("[%0t] UNEXPECTED EXTRA COMMIT #%0d: R%0d <= 0x%04h (program should be spinning in its halt loop -- a not-taken branch likely fired wrongly, or a taken-branch decoy leaked through)",
               $time, commit_idx, rf_waddr_commit_dbg, rf_wdata_commit_dbg);
        fail = 1;
      end
      else begin
        if (rf_waddr_commit_dbg !== exp_waddr[commit_idx]) begin
          $error("[%0t] commit #%0d: waddr mismatch. got R%0d, expected R%0d",
                 $time, commit_idx, rf_waddr_commit_dbg, exp_waddr[commit_idx]);
          fail = 1;
        end
        if (rf_wdata_commit_dbg !== exp_wdata[commit_idx]) begin
          $error("[%0t] commit #%0d: wdata mismatch on R%0d. got 0x%04h, expected 0x%04h -- if commit #6 (R7) shows 0x0000 or is simply missing here, the CCR-preservation check failed: the adc at the branch landing point wrongly saw C=0 instead of the C=1 established before the branch",
                 $time, commit_idx, rf_waddr_commit_dbg, rf_wdata_commit_dbg, exp_wdata[commit_idx]);
          fail = 1;
        end
      end

      commit_idx = commit_idx + 1;
    end
  end

  initial begin
    repeat (6000) begin
      @(posedge clk);
      if (rst_n && commit_idx >= N_EXPECT) begin
        repeat (10) @(posedge clk);

        if (dut.ccr_C_q !== EXP_CCR_C) begin
          $error("Final CCR.C mismatch: got %0b, expected %0b", dut.ccr_C_q, EXP_CCR_C);
          fail = 1;
        end
        if (dut.ccr_Z_q !== EXP_CCR_Z) begin
          $error("Final CCR.Z mismatch: got %0b, expected %0b", dut.ccr_Z_q, EXP_CCR_Z);
          fail = 1;
        end

        if (fail) $display("[%0t] FAIL: branches test failed (see errors above)", $time);
        else      $display("[%0t] PASS: all %0d commits (BEQ/BLT/BLE taken+not-taken, CCR-preservation on branch redirect) and final CCR matched golden model", $time, N_EXPECT);

        $stop;
      end
    end

    $error("TIMEOUT: did not observe %0d expected commits (saw %0d)", N_EXPECT, commit_idx);
    $stop;
  end

endmodule
