`timescale 1ns/1ps
// R0 is a read-only alias of the current instruction PC; writes to R0 are ignored.
// ============================================================================
// tb_addfam_test.sv
//
// Drives cpu_top with addfam_test.mem: full ADD-family coverage.
//   ADA, ACA           - unconditional, established as the baseline results
//   AWC, ACW           - unconditional, carry-in checked by comparing against
//                        the ADA/ACA baseline + exactly 1 (proves the
//                        carry-in path is really wired, not stuck at 0)
//   ADC, ADZ, ACC, ACZ - each gets a predicated-TRUE case (must commit) and
//                        a predicated-FALSE case immediately after it (must
//                        NOT commit at all)
//
// Same commit-sequence-checking style as the other testbenches: a missing
// commit where a TRUE case was expected means predication wrongly blocked
// it; an extra/unexpected commit where a FALSE case sits means predication
// wrongly let it through.
// ============================================================================

module tb_addfam_test;

  logic clk;
  logic rst_n;

  logic        rf_we_commit_dbg;
  logic [2:0]  rf_waddr_commit_dbg;
  logic [15:0] rf_wdata_commit_dbg;

  initial clk = 1'b0;
  always #5 clk = ~clk;

  cpu_top #(
    .IM_DEPTH(256),
    .IM_FILE ("addfam_test.mem"),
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
  // Golden expected commit sequence (program order). Predicated-FALSE
  // cases (adc[08], adz[11], acc[15], acz[17] in the .mem comments) are
  // deliberately absent -- any commit appearing where one of those sits
  // means predication wrongly let it fire.
  // --------------------------------------------------------------------
  localparam int N_EXPECT = 15;

  logic [2:0]  exp_waddr [0:N_EXPECT-1] = '{1,2,3,4,5,4,5,3,6,3,4,3,6,3,3};
  logic [15:0] exp_wdata [0:N_EXPECT-1] = '{
    16'h00f0, 16'h000f, 16'h00ff, 16'h00e0, 16'h0100, 16'h00e0, 16'h00e1,
    16'h00ff, 16'h0000, 16'h00ff, 16'h00e0, 16'h00e0, 16'h0000, 16'h00e0, 16'h0000
  };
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
        $error("[%0t] UNEXPECTED EXTRA COMMIT #%0d: R%0d <= 0x%04h (a predicated-FALSE ADD-family instruction likely fired when it shouldn't have)",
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
        repeat (10) @(posedge clk);

        if (dut.ccr_C_q !== EXP_CCR_C) begin
          $error("Final CCR.C mismatch: got %0b, expected %0b", dut.ccr_C_q, EXP_CCR_C);
          fail = 1;
        end
        if (dut.ccr_Z_q !== EXP_CCR_Z) begin
          $error("Final CCR.Z mismatch: got %0b, expected %0b", dut.ccr_Z_q, EXP_CCR_Z);
          fail = 1;
        end

        if (fail) $display("[%0t] FAIL: ADD-family test failed (see errors above)", $time);
        else      $display("[%0t] PASS: all %0d commits (ADA/ADC/ADZ/AWC/ACA/ACC/ACZ/ACW) and final CCR matched golden model", $time, N_EXPECT);

        $stop;
      end
    end

    $error("TIMEOUT: did not observe %0d expected commits (saw %0d)", N_EXPECT, commit_idx);
    $stop;
  end

endmodule
