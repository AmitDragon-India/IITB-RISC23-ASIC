module reg_file (
    input  logic        clk,
    input  logic        rst_n,

    input  logic [15:0] pc_now,     // PC of the instruction currently reading (RF stage)

    input  logic [2:0]  raddr_a,
    input  logic [2:0]  raddr_b,
    output logic [15:0] rdata_a,
    output logic [15:0] rdata_b,

    input  logic        we,
    input  logic [2:0]  waddr,
    input  logic [15:0] wdata
);
    logic [15:0] regs [1:7];   // R0 is no longer a real storage slot at all

    always_comb begin
        rdata_a = (raddr_a == 3'd0) ? pc_now : regs[raddr_a];
        rdata_b = (raddr_b == 3'd0) ? pc_now : regs[raddr_b];

        if (we && (waddr != 3'd0) && (waddr == raddr_a)) rdata_a = wdata;
        if (we && (waddr != 3'd0) && (waddr == raddr_b)) rdata_b = wdata;
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            integer i;
            for (i = 1; i < 8; i = i + 1)
                regs[i] <= 16'h0000;
        end
        else if (we && (waddr != 3'd0)) begin
            regs[waddr] <= wdata;
        end
    end
endmodule
