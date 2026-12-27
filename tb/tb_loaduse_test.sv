`timescale 1ns/1ps
// R0 is a read-only alias of the current instruction PC; writes to R0 are ignored.
// ============================================================================
// tb_loaduse_test.sv
//
// Drives cpu_top with loaduse_test.mem: six load-use dependency cases, each
// a load immediately followed by an instruction that depends on the loaded
// value (as an address base, as store data, or as a jump target):
//
//   case1: lw -> lw   (dependency on A_RB, the base register)
//   case2: lw -> sw   (dependency on A_RB, the address base)
//   case3: lw -> sw   (dependency on the STORE-DATA register, not address)
//   case4: lw -> jlr  (dependency on A_RB, the jump target register)
//   case5: lw -> jri  (dependency on A_RA, the jump target register)
//   case6: lw -> jal  (negative control: JAL has no register operand at all,
//                      must not be affected by the immediately-preceding load)
//
// Checked purely by commit VALUE correctness: if the load-use hazard unit
// fails to stall (or forwarding grabs the wrong source), the dependent
// instruction ends up using the LOAD'S OWN ADDRESS instead of its loaded
// DATA -- a clearly different, wrong value. Decoy instructions after each
// jump must never commit at all (proves the jump itself, and the squash of
// the wrong-path instructions behind it, both work).
// ============================================================================

module tb_loaduse_test;

  logic clk;
  logic rst_n;

  logic        rf_we_commit_dbg;
  logic [2:0]  rf_waddr_commit_dbg;
  logic [15:0] rf_wdata_commit_dbg;

  initial clk = 1'b0;
  always #5 clk = ~clk;

  cpu_top #(
    .IM_DEPTH(256),
    .IM_FILE ("loaduse_test.mem"),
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
  // Golden expected commit sequence (program order, control flow taken,
  // decoys correctly excluded). From loaduse_test.mem's golden simulator.
  // --------------------------------------------------------------------
  localparam int N_EXPECT = 18;

  logic [2:0]  exp_waddr [0:N_EXPECT-1] = '{
    1,2,3,4,5,6,4,7,1,5,6,4,3,6,1,6,4,5
  };
  logic [15:0] exp_wdata [0:N_EXPECT-1] = '{
    16'h0004, 16'h0000, 16'h00bb, 16'h0004, 16'h00bb, 16'h00cc,
    16'h0004, 16'h00cc, 16'h00cc, 16'h00cc, 16'h0026, 16'h0026,
    16'h0024, 16'h0030, 16'h0030, 16'h0004, 16'h0034, 16'h0000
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
        $error("[%0t] UNEXPECTED EXTRA COMMIT #%0d: R%0d <= 0x%04h (a decoy leaked through a jump, or a spurious extra write happened)",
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
          $error("[%0t] commit #%0d: wdata mismatch on R%0d. got 0x%04h, expected 0x%04h -- if this landed near a load-use case, the dependent instruction likely used the load's own ADDRESS instead of its loaded DATA (load-use stall/forward failure)",
                 $time, commit_idx, rf_waddr_commit_dbg, rf_wdata_commit_dbg, exp_wdata[commit_idx]);
          fail = 1;
        end
      end

      commit_idx = commit_idx + 1;
    end
  end

  initial begin
    repeat (8000) begin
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

        if (fail) $display("[%0t] FAIL: load-use hazard test failed (see errors above)", $time);
        else      $display("[%0t] PASS: all %0d commits (LW/SW/JLR/JRI/JAL load-use dependencies) and final CCR matched golden model", $time, N_EXPECT);

        $stop;
      end
    end

    $error("TIMEOUT: did not observe %0d expected commits (saw %0d)", N_EXPECT, commit_idx);
    $stop;
  end

endmodule
