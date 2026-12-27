
module qspi_controller (

    input  logic        clk,
    input  logic        rst_n,

    // Read request interface
    input  logic        req_valid,
    output logic        req_ready,
    input  logic [23:0] req_addr,

    // Read response interface
    output logic        resp_valid,
    input  logic        resp_ready,
    output logic [15:0] resp_data,

    // External QSPI interface
    output logic        qspi_cs_n,
    output logic        qspi_sck,
    output logic [3:0]  qspi_dq_o,
    input  logic [3:0]  qspi_dq_i,
    output logic [3:0]  qspi_dq_oe
);

    typedef enum logic [2:0] {
        IDLE,
        HEADER,
        DUMMY,
        RX_DATA,
        FINISH,
        RESPONSE
    } state_t;

    state_t state;

    logic [31:0] header_shift;
    logic [15:0] rx_shift;
    logic [5:0]  count;

    // Request and response handshakes
    assign req_ready  = rst_n && (state == IDLE);
    assign resp_valid = (state == RESPONSE);

    // Chip select remains low during transaction
    assign qspi_cs_n =
        (state == IDLE) || (state == RESPONSE);

    // Data direction control
    always_comb begin

        qspi_dq_o  = 4'b0000;
        qspi_dq_oe = 4'b0000;

        // Single-bit command/address transmission
        if (state == HEADER) begin
            qspi_dq_o[0] = header_shift[31];
            qspi_dq_oe   = 4'b0001;
        end

    end

    // Main QSPI state machine
    always_ff @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            state        <= IDLE;
            qspi_sck     <= 1'b0;
            header_shift <= 32'd0;
            rx_shift     <= 16'd0;
            resp_data    <= 16'd0;
            count        <= 6'd0;

        end

        else begin

            case (state)

                IDLE: begin

                    qspi_sck <= 1'b0;
                    count    <= 6'd0;

                    if (req_valid && req_ready) begin

                        header_shift <= {8'h6B, req_addr};
                        rx_shift     <= 16'd0;
                        state        <= HEADER;

                    end
                end

                HEADER: begin

                    if (!qspi_sck) begin

                        // Rising SCLK edge
                        qspi_sck <= 1'b1;

                    end

                    else begin

                        // Falling SCLK edge
                        qspi_sck <= 1'b0;

                        header_shift <= {
                            header_shift[30:0], 1'b0
                        };

                        if (count == 6'd31) begin

                            count <= 6'd0;
                            state <= DUMMY;

                        end

                        else
                            count <= count + 6'd1;

                    end
                end

                DUMMY: begin

                    if (!qspi_sck)
                        qspi_sck <= 1'b1;

                    else begin

                        qspi_sck <= 1'b0;

                        if (count == 6'd7) begin

                            count <= 6'd0;
                            state <= RX_DATA;

                        end

                        else
                            count <= count + 6'd1;

                    end
                end

                RX_DATA: begin

                    if (!qspi_sck) begin

                        // Capture four bits per rising edge
                        qspi_sck <= 1'b1;

                        rx_shift <= {
                            rx_shift[11:0],
                            qspi_dq_i
                        };

                    end

                    else begin

                        qspi_sck <= 1'b0;

                        if (count == 6'd3) begin

                            resp_data <= rx_shift;
                            count     <= 6'd0;
                            state     <= FINISH;

                        end

                        else
                            count <= count + 6'd1;

                    end
                end

                FINISH: begin

                    qspi_sck <= 1'b0;
                    state    <= RESPONSE;

                end

                RESPONSE: begin

                    qspi_sck <= 1'b0;

                    if (resp_ready)
                        state <= IDLE;

                end

                default: begin

                    state    <= IDLE;
                    qspi_sck <= 1'b0;

                end

            endcase
        end
    end

endmodule
