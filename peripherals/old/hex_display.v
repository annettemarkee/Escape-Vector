module hex_display (
    input  wire        clk,
    input  wire        reset,


    // Arbiter interface
    output reg         hex_display_req,
    input  wire        hex_display_grant,
    output wire [15:0]  hex_display_addr,
    input  wire [15:0] ram_data_out_b,
    output wire         hex_display_we,
    output reg         hex_done,

    // 7-seg output pins
    output wire [6:0] HEX0,
    output wire [6:0] HEX1,
    output wire [6:0] HEX2,
    output wire [6:0] HEX3,
    output wire [6:0] HEX4,
    output wire [6:0] HEX5
);

    assign hex_display_we = 1'b0; // READ ONLY, NEVER WRITE

    // Store the returned values for display
    reg [15:0] value_0;
    reg [15:0] value_1;
    reg [15:0] value_2;
    reg [1:0] read_index;

    // State machine
    localparam IDLE    = 2'b00;
    localparam REQUEST = 2'b01;
    localparam READ    = 2'b10;
    localparam DONE    = 2'b11;

    // Registers for current and next state
    reg [1:0] state;

    localparam BASE_ADDR = 16'hA000;

    assign hex_display_addr = BASE_ADDR + read_index;

    reg data_valid;

    // Move between states
    always @(state) begin
            case (state)
                IDLE: begin
                    hex_display_req <= 0;
                    hex_done <= 0;
                end

                REQUEST: begin
                    hex_display_req <= 1;
                    hex_done <= 0;
                end
                READ: begin
                    hex_display_req <= 1;
                    hex_done <= 0;
                end

                DONE: begin
                    hex_display_req <= 0;
                    hex_done <= 1;
                end

                default: begin
                end
            endcase
    end

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            read_index <= 0;
            value_0 <= 0;
            value_1 <= 0;
            value_2 <= 0;
            state <= IDLE;
        end else begin 

            case (state)
                IDLE: begin
                    state <= REQUEST;
                end

                REQUEST: begin
                    if (hex_display_grant) begin
                        state <= READ;
                    end
                end

                READ: begin
                    case (read_index)
                        0: value_0 <= ram_data_out_b;
                        1: value_1 <= ram_data_out_b;
                        2: value_2 <= ram_data_out_b;

                    endcase
                    if (read_index == 2) begin
                        read_index <= 0;
                    end else begin
                        read_index <= read_index + 1;
                    end
                    state <= DONE; // if last read, go to DONE
                end

                DONE: begin
                    state <= IDLE;
                end

                default: begin
                    state <= IDLE;
                end
            endcase

        end
    end



        // 7 Segment Converters
    bch_to_sev_seg seg_decoder_0 (
        .bch(value_0[3:0]),
        .seven_seg(HEX0)
    );

    bch_to_sev_seg seg_decoder_1 (
        .bch(value_0[7:4]),
        .seven_seg(HEX1)
    );

    bch_to_sev_seg seg_decoder_2 (
        .bch(value_1[3:0]),
        .seven_seg(HEX2)
    );

    bch_to_sev_seg seg_decoder_3 (
        .bch(value_1[7:4]),
        .seven_seg(HEX3)
    );

        bch_to_sev_seg seg_decoder_4 (
        .bch(value_2[3:0]),
        .seven_seg(HEX4)
    );

    bch_to_sev_seg seg_decoder_5 (
        .bch(value_2[7:4]),
        .seven_seg(HEX5)
    );

endmodule
