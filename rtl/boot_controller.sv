
module boot_controller (

    input  logic        clk,
    input  logic        rst_n,

    // QSPI read request
    output logic        req_valid,
    input  logic        req_ready,
    output logic [23:0] req_addr,

    // QSPI read response
    input  logic        resp_valid,
    output logic        resp_ready,
    input  logic [15:0] resp_data,

    // Processor subsystem boot interface
    output logic        boot_valid,
    input  logic        boot_ready,
    output logic        boot_is_data,
    output logic [7:0]  boot_addr,
    output logic [15:0] boot_wdata,
    output logic        boot_finish,

    output logic        boot_done
);

    typedef enum logic [2:0] {

        REQUEST,
        WAIT_RESPONSE,
        WRITE_SRAM,
        FINISH,
        DONE

    } state_t;

    state_t state;

    logic [8:0]  word_index;
    logic [15:0] word_buffer;

    // Flash read interface
    assign req_valid =
        rst_n && (state == REQUEST);

    assign req_addr =
        {14'b0, word_index, 1'b0};

    assign resp_ready =
        rst_n && (state == WAIT_RESPONSE);

    // SRAM boot interface
    assign boot_valid =
        rst_n && (state == WRITE_SRAM);

    assign boot_is_data = word_index[8];
    assign boot_addr    = word_index[7:0];
    assign boot_wdata   = word_buffer;

    assign boot_finish =
        rst_n && (state == FINISH);

    assign boot_done =
        (state == DONE);

    // Boot control FSM
    always_ff @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            state       <= REQUEST;
            word_index  <= 9'd0;
            word_buffer <= 16'd0;

        end

        else begin

            case (state)

                REQUEST: begin

                    if (req_valid && req_ready)
                        state <= WAIT_RESPONSE;

                end

                WAIT_RESPONSE: begin

                    if (resp_valid && resp_ready) begin

                        word_buffer <= resp_data;
                        state       <= WRITE_SRAM;

                    end
                end

                WRITE_SRAM: begin

                    if (boot_valid && boot_ready) begin

                        if (word_index == 9'd511) begin

                            state <= FINISH;

                        end

                        else begin

                            word_index <= word_index + 9'd1;
                            state      <= REQUEST;

                        end
                    end
                end

                FINISH: begin

                    if (boot_ready)
                        state <= DONE;

                end

                DONE: begin

                    state <= DONE;

                end

                default: begin

                    state      <= REQUEST;
                    word_index <= 9'd0;

                end

            endcase
        end
    end

endmodule
