module hex_display_writer (
    input  wire        clk,
    input  wire        reset,


    // Arbiter interface
    output reg         hex_display_req,
    input  wire        hex_display_grant,
    output reg [15:0]  hex_display_addr,
    input  wire [15:0] ram_data_out_b,
    output reg         hex_display_we,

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

    // FSM
    typedef enum logic [1:0] {
        IDLE,
        REQUEST,
        READ,
        DONE
    } state_t;

    state_t state, next_state;

    localparam BASE_ADDR = 16'hA000;

    // Move between states
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= IDLE;
            read_index <= 0;
            hex_display_req <= 0;
        end else begin
            state <= next_state;
        end
    end

    always @(*) begin
        next_state = state;

        case (state)
            IDLE: begin
                hex_display_req = 1;
                next_state = REQUEST;
            end

            REQUEST: begin
                hex_display_req = 1;
                if (hex_display_grant)
                    next_state = READ;
            end

            READ: begin
                hex_display_req = 1;
                next_state = (read_index == 2) ? DONE : REQUEST; // if last read, go to DONE
            end

            DONE: begin
                hex_display_req = 0;
                next_state = IDLE;
            end
        endcase
    end

    // Generate memory address
     always @(*) begin
        hex_display_addr = BASE_ADDR + read_index;
    end

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            value_0 <= 0;
            value_1 <= 0;
            value_2 <= 0;
        end else if (state == READ) begin
            case (read_index)
                0: value_0 <= ram_data_out_b;
                1: value_1 <= ram_data_out_b;
                2: value_2 <= ram_data_out_b;
            endcase

            read_index <= read_index + 1;
        end
    end

        // 7 Segment Converters
    bch_to_sev_seg seg_decoder_x0_high (
        .bch(value_0[3:0]),
        .seven_seg(HEX0)
    );

    bch_to_sev_seg seg_decoder_x1_high (
        .bch(val_0[7:4]),
        .seven_seg(HEX1)
    );

    bch_to_sev_seg seg_decoder_x2_high (
        .bch(val_1[3:0]),
        .seven_seg(HEX2)
    );

    bch_to_sev_seg seg_decoder_x3_high (
        .bch(val_1[7:4]),
        .seven_seg(HEX3)
    );

        bch_to_sev_seg seg_decoder_x2_high (
        .bch(val_2[3:0]),
        .seven_seg(HEX4)
    );

    bch_to_sev_seg seg_decoder_x3_high (
        .bch(val_2[7:4]),
        .seven_seg(HEX5)
    );

endmodule
