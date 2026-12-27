module forwarding_unit (
    // ------------------------------------------------------------
    // Resolved source information for instruction currently in EX
    // ------------------------------------------------------------
    input  logic       ex_opA_is_reg,
    input  logic       ex_opB_is_reg,

    input  logic [2:0] ex_opA_src_reg,
    input  logic [2:0] ex_opB_src_reg,

    // SW store-data source is RA
    input  logic [2:0] ex_ra,

    // ------------------------------------------------------------
    // EX/MEM-stage producer
    // ------------------------------------------------------------
    input  logic       exmem_rf_we,
    input  logic [2:0] exmem_rf_waddr,

    // ------------------------------------------------------------
    // MEM/WB-stage producer
    // ------------------------------------------------------------
    input  logic       memwb_rf_we,
    input  logic [2:0] memwb_rf_waddr,

    // ------------------------------------------------------------
    // Forward select outputs
    //
    // 00: use original RF/EX value
    // 10: forward from EX/MEM
    // 01: forward from MEM/WB
    // ------------------------------------------------------------
    output logic [1:0] fwdA_sel,
    output logic [1:0] fwdB_sel,
    output logic [1:0] fwdS_sel
);

    localparam logic [1:0] FWD_NONE   = 2'b00;
    localparam logic [1:0] FWD_MEM_WB = 2'b01;
    localparam logic [1:0] FWD_EX_MEM = 2'b10;

    always_comb begin
        // Safe defaults
        fwdA_sel = FWD_NONE;
        fwdB_sel = FWD_NONE;
        fwdS_sel = FWD_NONE;

        // --------------------------------------------------------
        // Operand A forwarding
        // EX/MEM has priority over MEM/WB
        // --------------------------------------------------------
        if (ex_opA_is_reg &&
            exmem_rf_we &&
            (exmem_rf_waddr != 3'd0) &&
            (exmem_rf_waddr == ex_opA_src_reg)) begin

            fwdA_sel = FWD_EX_MEM;
        end
        else if (ex_opA_is_reg &&
                 memwb_rf_we &&
                 (memwb_rf_waddr != 3'd0) &&
                 (memwb_rf_waddr == ex_opA_src_reg)) begin

            fwdA_sel = FWD_MEM_WB;
        end

        // --------------------------------------------------------
        // Operand B forwarding
        // EX/MEM has priority over MEM/WB
        // --------------------------------------------------------
        if (ex_opB_is_reg &&
            exmem_rf_we &&
            (exmem_rf_waddr != 3'd0) &&
            (exmem_rf_waddr == ex_opB_src_reg)) begin

            fwdB_sel = FWD_EX_MEM;
        end
        else if (ex_opB_is_reg &&
                 memwb_rf_we &&
                 (memwb_rf_waddr != 3'd0) &&
                 (memwb_rf_waddr == ex_opB_src_reg)) begin

            fwdB_sel = FWD_MEM_WB;
        end

        // --------------------------------------------------------
        // Store-data forwarding
        //
        // SW format:
        //   RA = value written to memory
        //   RB = address-base register
        //
        // The address-base dependency is handled by fwdA_sel.
        // The stored-value dependency is handled here by fwdS_sel.
        // --------------------------------------------------------
        if (exmem_rf_we &&
            (exmem_rf_waddr != 3'd0) &&
            (exmem_rf_waddr == ex_ra)) begin

            fwdS_sel = FWD_EX_MEM;
        end
        else if (memwb_rf_we &&
                 (memwb_rf_waddr != 3'd0) &&
                 (memwb_rf_waddr == ex_ra)) begin

            fwdS_sel = FWD_MEM_WB;
        end
    end

endmodule
