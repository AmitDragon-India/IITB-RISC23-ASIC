module load_use_hazard_unit (
    // Load currently in EX
    input  logic       ex_mem_rd,
    input  logic       ex_rf_we,
    input  logic [2:0] ex_rf_waddr,

    // Consumer currently in RF
    input  logic       rf_opA_is_reg,
    input  logic       rf_opB_is_reg,

    input  logic [2:0] rf_opA_src_reg,
    input  logic [2:0] rf_opB_src_reg,

    // SW data source
    input  logic       rf_mem_wr,
    input  logic [2:0] rf_store_src_reg,

    // Pipeline controls
    output logic       stall_pc,
    output logic       stall_if_id,
    output logic       stall_id_rf,
    output logic       flush_id_rf,
    output logic       flush_rf_ex
);

    logic load_in_ex;
    logic hazard_opA;
    logic hazard_opB;
    logic hazard_store;

    always_comb begin
        stall_pc     = 1'b0;
        stall_if_id  = 1'b0;
        stall_id_rf  = 1'b0;
        flush_id_rf  = 1'b0;
        flush_rf_ex  = 1'b0;

        hazard_opA   = 1'b0;
        hazard_opB   = 1'b0;
        hazard_store = 1'b0;

        load_in_ex =
            ex_mem_rd &&
            ex_rf_we &&
            (ex_rf_waddr != 3'd0);

        if (load_in_ex) begin
            hazard_opA =
                rf_opA_is_reg &&
                (ex_rf_waddr == rf_opA_src_reg);

            hazard_opB =
                rf_opB_is_reg &&
                (ex_rf_waddr == rf_opB_src_reg);

            hazard_store =
                rf_mem_wr &&
                (ex_rf_waddr == rf_store_src_reg);
        end

        if (hazard_opA || hazard_opB || hazard_store) begin
            stall_pc     = 1'b1;
            stall_if_id  = 1'b1;
            stall_id_rf  = 1'b1;

            // Load proceeds; dependent instruction remains in RF
            flush_rf_ex  = 1'b1;
            flush_id_rf  = 1'b0;
        end
    end

endmodule
