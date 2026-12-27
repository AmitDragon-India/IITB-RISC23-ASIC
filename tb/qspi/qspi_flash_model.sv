
`timescale 1ns/1ps

module qspi_flash_model #(

    parameter int MEM_BYTES = 1024,
    parameter INIT_FILE = ""

)(
    input  logic       cs_n,
    input  logic       sck,

    input  logic [3:0] host_dq_o,
    input  logic [3:0] host_dq_oe,

    output logic [3:0] flash_dq_o,
    output logic [3:0] flash_dq_oe
);

    logic [7:0] mem [0:MEM_BYTES-1];

    logic [31:0] header;
    logic [23:0] flash_addr;

    int edge_count = 0;
    int transactions = 0;

    bit active = 0;

    // Flash memory initialization
    initial begin

        flash_dq_o  = 4'b0000;
        flash_dq_oe = 4'b0000;

        for (int i = 0; i < MEM_BYTES; i++)
            mem[i] = 8'hFF;

        if (INIT_FILE != "")
            $readmemh(INIT_FILE, mem);

    end

    // Start transaction
    always @(negedge cs_n) begin

        header     = 32'd0;
        flash_addr = 24'd0;
        edge_count = 0;
        active     = 1;

    end

    // Capture command and address
    always @(posedge sck) begin

        if (!cs_n) begin

            if (edge_count < 32) begin

                if (host_dq_oe !== 4'b0001)
                    $fatal(1, "Incorrect header pin direction");

                header = {
                    header[30:0],
                    host_dq_o[0]
                };

                if (edge_count == 31) begin

                    if (header[31:24] !== 8'h6B)
                        $fatal(1, "Incorrect QSPI command");

                    flash_addr = header[23:0];

                    if ((int'(flash_addr) + 1) >= MEM_BYTES)
                        $fatal(1, "Flash address out of range");

                    $display("PASS: Command=%h Address=%h",
                             header[31:24], flash_addr);

                end
            end

            else if (edge_count < 40) begin

                if (host_dq_oe !== 4'b0000)
                    $fatal(1, "Host drives pins during dummy clocks");

            end

            else if (edge_count < 44) begin

                if (host_dq_oe !== 4'b0000)
                    $fatal(1, "Host drives pins during read");

                if (flash_dq_oe !== 4'b1111)
                    $fatal(1, "Flash data not enabled");

            end

            else
                $fatal(1, "Unexpected extra SCLK edge");

            edge_count++;

        end
    end

    // Drive flash data on falling SCLK edges
    always @(negedge sck or posedge cs_n) begin

        if (cs_n) begin

            flash_dq_o  = 4'b0000;
            flash_dq_oe = 4'b0000;

        end

        else begin

            flash_dq_o  = 4'b0000;
            flash_dq_oe = 4'b0000;

            case (edge_count)

                40: begin
                    flash_dq_o  = mem[flash_addr][7:4];
                    flash_dq_oe = 4'b1111;
                end

                41: begin
                    flash_dq_o  = mem[flash_addr][3:0];
                    flash_dq_oe = 4'b1111;
                end

                42: begin
                    flash_dq_o  = mem[flash_addr+1][7:4];
                    flash_dq_oe = 4'b1111;
                end

                43: begin
                    flash_dq_o  = mem[flash_addr+1][3:0];
                    flash_dq_oe = 4'b1111;
                end

                default: begin
                    flash_dq_o  = 4'b0000;
                    flash_dq_oe = 4'b0000;
                end

            endcase
        end
    end

    // End transaction
    always @(posedge cs_n) begin

        if (active) begin

            if (edge_count != 44)
                $fatal(1, "Wrong number of SCLK cycles");

            transactions++;

            $display("PASS: Transaction completed with %0d clocks",
                     edge_count);

            active = 0;

        end
    end

endmodule
