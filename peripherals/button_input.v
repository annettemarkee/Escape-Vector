module button_fsm (
    input  wire clk,
    input  wire reset,
    input  wire gpio_in,
    output reg [15:0] button_state
);

    // FSM states
    localparam IDLE    = 2'b00;
    localparam PRESSED = 2'b01;
    localparam REQUEST = 2'b01;
    localparam WRITE = 2'b01;
    localparam DONE = 2'b01;

    reg state, next_state;

    // Internal signals (unpacked)
    reg currently_pressed;
    reg was_pressed;
    reg was_released;

    always @(state) begin
        case (state)
            IDLE: begin
                if (gpio_in)
                    next_state <= PRESSED;
                else
                    next_state = IDLE;
            end

            PRESSED: begin
                if (!gpio_in)
                    next_state = IDLE;
                else
                    next_state = PRESSED;
            end
        endcase
    end


    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state              <= IDLE;
            currently_pressed  <= 0;
            was_pressed        <= 0;
            was_released       <= 0;
            button_state       <= 16'd0;

        end else begin
            was_pressed  <= 0;
            was_released <= 0;

            // Update state
            state <= next_state;

            case (state)
                IDLE: begin
                    currently_pressed <= 0;
                    if (next_state == PRESSED)
                        was_pressed <= 1;     // rising
                end

                PRESSED: begin
                    currently_pressed <= 1;
                    if (next_state == IDLE)
                        was_released <= 1;    // falling
                end
            endcase


            button_state[0]    <= currently_pressed; // bit 0
            button_state[1]    <= was_pressed;       // bit 1
            button_state[2]    <= was_released;      // bit 2
            button_state[15:3] <= 0;
        end
    end

endmodule
