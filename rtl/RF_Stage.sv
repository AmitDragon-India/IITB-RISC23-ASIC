module rf_stage (
    // -------- from ID/RF pipeline --------
    input  logic [15:0] pc_in,
    input  logic [15:0] pc2_in,

    input  logic [2:0]  ra_in,
    input  logic [2:0]  rb_in,


    input  logic [15:0] imm6_sext_in,
    input  logic [15:0] imm9_sext_in,
    input  logic [15:0] imm9_zext_in,

    input  logic [1:0]  srcA_sel_in,
    input  logic [1:0]  srcB_sel_in,
    input  logic [1:0]  imm_sel_in,

    input  logic [2:0]  alu_op_in,
    input  logic        invert_b_in,
    input  logic        use_carry_in_in,

    input  logic        pred_en_in,
    input  logic [1:0]  pred_cz_in,
    input  logic        pred_is_w_in,

    input  logic        rf_we_cand_in,
    input  logic [2:0]  rf_waddr_in,
    input  logic [1:0]  wb_sel_in,

    input  logic        mem_rd_in,
    input  logic        mem_wr_in,

    input  logic        ccr_we_C_cand_in,
    input  logic        ccr_we_Z_cand_in,

    input  logic        is_branch_in,
    input  logic [1:0]  br_type_in,
    input  logic        is_jump_in,
    input  logic        is_link_in,
    input  logic        jump_is_reg_in,

	 /* verilator lint_off UNUSEDSIGNAL */
    input  logic        illegal_in,
	 /* verilator lint_on UNUSEDSIGNAL */

    // -------- register file read data --------
    input  logic [15:0] rf_rdata_a,   // data at address ra_in
    input  logic [15:0] rf_rdata_b,   // data at address rb_in

    // -------- outputs to EX stage --------
    output logic [15:0] opA_out,
    output logic [15:0] opB_out,
    output logic [15:0] store_data_out, // for SW (data to write to memory)

    // pass-through signals to EX (keep for now)
    output logic [15:0] pc_out,
    output logic [15:0] pc2_out,

    output logic [2:0]  ra_out,
	 
	 output logic [15:0] imm_eff_out,

    output logic [2:0]  alu_op_out,
    output logic        invert_b_out,
    output logic        use_carry_in_out,

    output logic        pred_en_out,
    output logic [1:0]  pred_cz_out,
    output logic        pred_is_w_out,

    output logic        rf_we_cand_out,
    output logic [2:0]  rf_waddr_out,
    output logic [1:0]  wb_sel_out,

    output logic        mem_rd_out,
    output logic        mem_wr_out,

    output logic        ccr_we_C_cand_out,
    output logic        ccr_we_Z_cand_out,

    output logic        is_branch_out,
    output logic [1:0]  br_type_out,
    output logic        is_jump_out,
    output logic        is_link_out,
    output logic        jump_is_reg_out,

	 
	 
	 output logic       opA_is_reg_out,
	 output logic       opB_is_reg_out,
	 output logic [2:0] opA_src_reg_out,
	 output logic [2:0] opB_src_reg_out
);

    // ----------------------------
    // local encodings (match ID stage)
    // ----------------------------
    localparam logic [1:0] A_RA      = 2'd0;
    localparam logic [1:0] A_RB      = 2'd1;
    localparam logic [1:0] A_PC      = 2'd2;

    localparam logic [1:0] B_REG     = 2'd0;
    localparam logic [1:0] B_IMM     = 2'd1;
    localparam logic [1:0] B_CONST2  = 2'd2;

    localparam logic [1:0] IMM6_SEXT = 2'd0;
    localparam logic [1:0] IMM9_SEXT = 2'd1;
    localparam logic [1:0] IMM9_ZEXT = 2'd2;

    // ----------------------------
    // pass-through (combinational)
    // ----------------------------
    always_comb begin
	 
        pc_out  = pc_in;
        pc2_out = pc2_in;

        ra_out     = ra_in;


        alu_op_out        = alu_op_in;
        invert_b_out      = invert_b_in;
        use_carry_in_out  = use_carry_in_in;

        pred_en_out   = pred_en_in;
        pred_cz_out   = pred_cz_in;
        pred_is_w_out = pred_is_w_in;

        rf_we_cand_out = rf_we_cand_in;
        rf_waddr_out   = rf_waddr_in;
        wb_sel_out     = wb_sel_in;

        mem_rd_out = mem_rd_in;
        mem_wr_out = mem_wr_in;

        ccr_we_C_cand_out = ccr_we_C_cand_in;
        ccr_we_Z_cand_out = ccr_we_Z_cand_in;

        is_branch_out   = is_branch_in;
        br_type_out     = br_type_in;
        is_jump_out     = is_jump_in;
        is_link_out     = is_link_in;
        jump_is_reg_out = jump_is_reg_in;

    end

    // ----------------------------
    // immediate select
    // ----------------------------
    logic [15:0] imm_eff;

    always_comb begin
        unique case (imm_sel_in)
            IMM6_SEXT: imm_eff = imm6_sext_in;
            IMM9_SEXT: imm_eff = imm9_sext_in;
            IMM9_ZEXT: imm_eff = imm9_zext_in;
            default:  imm_eff = 16'h0000;
        endcase
    end
	 
	 assign imm_eff_out = imm_eff;

    // ----------------------------
    // store data for SW
    // SW format: sw ra, rb, imm6 -> store RA value
    // ----------------------------
    always_comb begin
        store_data_out = rf_rdata_a;  // RA data always available
		  
    end

    // ----------------------------
// Operand muxes for EX
// ----------------------------
always_comb begin
    // Safe defaults
    opA_out         = 16'h0000;
    opB_out         = 16'h0000;

    opA_is_reg_out  = 1'b0;
    opB_is_reg_out  = 1'b0;

    opA_src_reg_out = 3'd0;
    opB_src_reg_out = 3'd0;

    // ----------------------------
    // Operand A
    // ----------------------------
    unique case (srcA_sel_in)
        A_RA: begin
            opA_out         = rf_rdata_a;
            opA_is_reg_out  = 1'b1;
            opA_src_reg_out = ra_in;
        end

        A_RB: begin
            opA_out         = rf_rdata_b;
            opA_is_reg_out  = 1'b1;
            opA_src_reg_out = rb_in;
        end

        A_PC: begin
            opA_out         = pc_in;
            opA_is_reg_out  = 1'b0;
            opA_src_reg_out = 3'd0;
        end

        default: begin
            opA_out         = 16'h0000;
            opA_is_reg_out  = 1'b0;
            opA_src_reg_out = 3'd0;
        end
    endcase

    // ----------------------------
    // Operand B
    // ----------------------------
    unique case (srcB_sel_in)
        B_REG: begin
            opB_out         = rf_rdata_b;
            opB_is_reg_out  = 1'b1;
            opB_src_reg_out = rb_in;
        end

        B_IMM: begin
            opB_out         = imm_eff;
            opB_is_reg_out  = 1'b0;
            opB_src_reg_out = 3'd0;
        end

        B_CONST2: begin
            opB_out         = 16'd2;
            opB_is_reg_out  = 1'b0;
            opB_src_reg_out = 3'd0;
        end

        default: begin
            opB_out         = 16'h0000;
            opB_is_reg_out  = 1'b0;
            opB_src_reg_out = 3'd0;
        end
    endcase
end

endmodule
