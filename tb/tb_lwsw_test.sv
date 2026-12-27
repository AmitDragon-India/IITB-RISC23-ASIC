`timescale 1ns/1ps
// R0 is a read-only alias of the current instruction PC; writes to R0 are ignored.
// ============================================================================
// tb_lwsw_test.sv
//
// LW/SW both "modify the zero flag" per spec, but the spec never says
// whether Z should reflect the memory ADDRESS or the loaded/stored DATA.
// The current RTL computes Z from alu_res_out, which for LW/SW is the
// ADDRESS (not the data) -- this TB doesn't assume that's wrong, it just
// measures it directly and reports which one your RTL actually does.
//
// 4 complementary probe cases, each immediately followed by an "ndz"
// (NAND predicated on Z) reveal instruction that only commits if Z==1:
//
//   Case A (SW): addr=0 (zero),      data=0x00AA (nonzero)
//   Case B (SW): addr=2 (nonzero),   data=0x0000 (zero)
//   Case C (LW): addr=0 (zero),      data=0x00AA (nonzero, loaded back)
//   Case D (LW): addr=2 (nonzero),   data=0x0000 (zero, loaded back)
//
// ADDRESS-based Z  => A and C fire, B and D do not
// DATA-based Z     => B and D fire, A and C do not
// Anything else    => inconsistent between LW/SW or between the two
//                      sub-cases -- worth a closer look either way.
// ============================================================================

module tb_lwsw_test;

  logic clk;
  logic rst_n;

  logic        rf_we_commit_dbg;
  logic [2:0]  rf_waddr_commit_dbg;
  logic [15:0] rf_wdata_commit_dbg;

  initial clk = 1'b0;
  always #5 clk = ~clk;

  cpu_top #(
    .IM_DEPTH(256),
    .IM_FILE ("lwsw_test.mem"),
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
  // The commits that MUST happen regardless of which Z-theory is true
  // (LW/SW's own register/memory effects never depend on the flag).
  // --------------------------------------------------------------------
  localparam int N_ALWAYS = 7;
  logic [2:0]  always_waddr [0:N_ALWAYS-1] = '{1, 2, 4, 5, 6, 7, 3};
  logic [15:0] always_wdata [0:N_ALWAYS-1] = '{
    16'h00aa, 16'h0000, 16'h0002, 16'h0000, 16'h00aa, 16'h0000, 16'h0000
  };

  localparam logic [2:0]  REVEAL_WADDR = 3'd3;
  localparam logic [15:0] REVEAL_WDATA = 16'hff55;

  int  expect_idx;
  bit  case_fired [0:3];   // A,B,C,D
  bit  fail;
  string case_name [0:3] = '{"A (SW, addr=0, data<>0)",
                              "B (SW, addr<>0, data=0)",
                              "C (LW, addr=0, data<>0)",
                              "D (LW, addr<>0, data=0)"};

  initial begin
    expect_idx = 0;
    fail       = 0;
    case_fired[0]=0; case_fired[1]=0; case_fired[2]=0; case_fired[3]=0;
  end

  // Diagnostic reveal sits right before always_commits[2],[4],[5],[6]
  function automatic int diag_slot(int idx);
    case (idx)
      2: diag_slot = 0; // case A
      4: diag_slot = 1; // case B
      5: diag_slot = 2; // case C
      6: diag_slot = 3; // case D
      default: diag_slot = -1;
    endcase
  endfunction

  always @(posedge clk) begin
    if (rst_n && rf_we_commit_dbg) begin
      $display("[%0t] WB: R%0d <= 0x%04h", $time, rf_waddr_commit_dbg, rf_wdata_commit_dbg);

      if (expect_idx < N_ALWAYS &&
          rf_waddr_commit_dbg === REVEAL_WADDR &&
          rf_wdata_commit_dbg === REVEAL_WDATA &&
          !(rf_waddr_commit_dbg === always_waddr[expect_idx] &&
            rf_wdata_commit_dbg === always_wdata[expect_idx])) begin
        // A diagnostic reveal fired (Z was 1 at that point).
        automatic int slot = diag_slot(expect_idx);
        if (slot == -1) begin
          $error("[%0t] unexpected reveal-shaped commit (R3<=0xff55) at a position with no diagnostic slot", $time);
          fail = 1;
        end else begin
          $display("      -> diagnostic case %s: Z was 1, reveal FIRED", case_name[slot]);
          case_fired[slot] = 1;
        end
      end
      else if (expect_idx < N_ALWAYS &&
               rf_waddr_commit_dbg === always_waddr[expect_idx] &&
               rf_wdata_commit_dbg === always_wdata[expect_idx]) begin
        automatic int slot = diag_slot(expect_idx);
        if (slot != -1) begin
          $display("      -> diagnostic case %s: Z was 0, reveal did NOT fire", case_name[slot]);
        end
        expect_idx = expect_idx + 1;
      end
      else begin
        if (expect_idx >= N_ALWAYS) begin
          $error("[%0t] UNEXPECTED EXTRA COMMIT: R%0d <= 0x%04h (program should be done)",
                 $time, rf_waddr_commit_dbg, rf_wdata_commit_dbg);
        end else begin
          $error("[%0t] commit mismatch: got R%0d <= 0x%04h, expected R%0d <= 0x%04h (commit #%0d)",
                 $time, rf_waddr_commit_dbg, rf_wdata_commit_dbg,
                 always_waddr[expect_idx], always_wdata[expect_idx], expect_idx);
        end
        fail = 1;
      end
    end
  end

  initial begin
    repeat (5000) begin
      @(posedge clk);
      if (rst_n && expect_idx >= N_ALWAYS) begin
        repeat (10) @(posedge clk);

        $display("");
        $display("==================== LW/SW Z-flag report ====================");
        $display(" Case A (SW, addr=0,    data<>0): %s", case_fired[0] ? "Z=1 (fired)" : "Z=0 (did not fire)");
        $display(" Case B (SW, addr<>0,   data=0) : %s", case_fired[1] ? "Z=1 (fired)" : "Z=0 (did not fire)");
        $display(" Case C (LW, addr=0,    data<>0): %s", case_fired[2] ? "Z=1 (fired)" : "Z=0 (did not fire)");
        $display(" Case D (LW, addr<>0,   data=0) : %s", case_fired[3] ? "Z=1 (fired)" : "Z=0 (did not fire)");

        if (case_fired[0] && case_fired[2] && !case_fired[1] && !case_fired[3])
          $display(" INTERPRETATION: Z is ADDRESS-based for both LW and SW.");
        else if (!case_fired[0] && !case_fired[2] && case_fired[1] && case_fired[3])
          $display(" INTERPRETATION: Z is DATA-based for both LW and SW.");
        else
          $display(" INTERPRETATION: inconsistent pattern -- doesn't cleanly match either theory, or LW and SW differ from each other. Needs a manual look.");
        $display("===============================================================");

        if (fail) $display("[%0t] FAIL: unexpected commit(s) -- see errors above", $time);
        else      $display("[%0t] DONE: all fixed commits matched; see Z-flag report above", $time);

        $stop;
      end
    end

    $error("TIMEOUT: did not observe all %0d fixed commits (saw %0d)", N_ALWAYS, expect_idx);
    $stop;
  end

endmodule
