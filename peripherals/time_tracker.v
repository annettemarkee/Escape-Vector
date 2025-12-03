module time_tracker (
    input  wire        clk,
    input  wire        reset,


    // Arbiter interface
    output reg         time_track_req,
    input  wire        time_track_grant,
    output wire [15:0]  time_track_addr,
    output  wire [15:0] ram_data_in_b,
    output wire         time_track_we,
    output reg        time_track_done,
    output wire [15:0]       time_data_out
);

    assign time_track_we = 1'b1; // WRITE ONLY
    assign time_data_out = 1;


    // State machine
    localparam IDLE    = 2'b00;
    localparam REQUEST = 2'b01;
    localparam WRITE    = 2'b10;
    localparam DONE    = 2'b11;

    // Registers for current and next state
    reg [1:0] state;

    localparam BASE_ADDR = 16'hA020;

    assign time_track_addr = BASE_ADDR;

    localparam DIVISOR = 50000;
    reg [15:0] counter;
    reg time_was_reached;

    always @(posedge clk or posedge reset) begin
    if (reset) begin
        counter           <= 0;
        time_was_reached  <= 0;
    end else begin
        // Default: not reached
        time_was_reached <= 0;

        if (counter == DIVISOR - 1) begin
            counter <= 0;
            time_was_reached <= 1;   // pulse for 1 cycle
        end else begin
            counter <= counter + 1;
        end
    end
end

    // Move between states
    always @(state) begin
            case (state)
                IDLE: begin
                    time_track_req <= 0;
                    time_track_done <= 0;
                end

                REQUEST: begin
                    time_track_req <= 1;
                    time_track_done <= 0;
                end
                WRITE: begin
                    time_track_req <= 1;
                    time_track_done <= 0;
                end

                DONE: begin
                    time_track_req <= 0;
                    time_track_done <= 1;
                end

                default: begin
                end
            endcase
    end

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= IDLE;
        end else begin

            case (state)
                IDLE: begin
                    if(time_was_reached)
                    state <= REQUEST;
                end

                REQUEST: begin
                    if (time_track_grant) begin
                        state <= WRITE;
                    end
                end

                WRITE: begin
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
endmodule