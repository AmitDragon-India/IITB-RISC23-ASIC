
module if_stage_sram (

    input  logic        clk,
    input  logic        rst_n,

    // Pipeline control
    input  logic        pc_we,
    input  logic        redirect_en,
    input  logic [15:0] redirect_pc,

    // SRAM interface
    output logic [15:0] imem_req_addr,
    input  logic [15:0] imem_rdata,

    // Outputs to IF/ID
    output logic [15:0] pc_f,
    output logic [15:0] pc2_f,
    output logic [15:0] instr_f
);

    logic [15:0] pc_q, pc_next;

    assign pc_f    = pc_q;
    assign pc2_f   = pc_q + 16'd2;
    assign instr_f = imem_rdata;

    // Next PC selection
    always_comb begin
        pc_next = pc2_f;

        if (redirect_en)
            pc_next = redirect_pc;
    end

    // Look-ahead SRAM addressing
    always_comb begin
        if (!rst_n)
            imem_req_addr = 16'h0000;
        else if (pc_we)
            imem_req_addr = pc_next;
        else
            imem_req_addr = pc_q;
    end

    // Program counter register
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            pc_q <= 16'h0000;
        else if (pc_we)
            pc_q <= pc_next;
    end

endmodule
