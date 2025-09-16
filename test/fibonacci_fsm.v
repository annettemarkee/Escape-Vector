// 

module fibonacci_fsm (
    input wire clock,
    reset,
    output reg flags_write_enable,
    output reg [15:0] regEnable,
    output reg [11:0] opcode,
    output reg [3:0] muxAsel,
    output reg [3:0] muxBsel,
    output reg regloadEnable,
    regload,
    output reg [6:0] HEX0,
    HEX1,
    HEX2,
    HEX3
);

    reg [3:0] state;

    // Internal logic
    always @(posedge clock) begin
        case (state)
            4'b0000: begin
                state <= 4'b0001;
            end
            4'b0001: begin
                state <= 4'b0010;
            end
            4'b0010: begin
                state <= 4'b0011;
            end
            4'b0011: begin
                state <= 4'b0100;
            end
            4'b0100: begin
                state <= 4'b0101;
            end
            4'b0101: begin
                state <= 4'b0110;
            end
            4'b0110: begin
                state <= 4'b0111;
            end
            4'b0111: begin
                state <= 4'b1000;
            end
            4'b1000: begin
                state <= 4'b1001;
            end
            4'b1001: begin
                state <= 4'b1010;
            end
            4'b1010: begin
                state <= 4'b1011;
            end
            4'b1011: begin
                state <= 4'b1100;
            end
            4'b1100: begin
                state <= 4'b1101;
            end
            4'b1101: begin
                state <= 4'b1110;
            end
            4'b1110: begin
                state <= 4'b1111;
            end
            4'b1111: begin
                // Don't do anstatething here, just stall until reset
                // state <= 4'b1111;
            end
        endcase
    end

    // Output logic
    // ALWAYS UPDATE ALL THE OUTPUTS SO THERE ARE NO LATCHES
    always @(state) begin
        case (state)
            4'b0000: begin
            end
            4'b0001: begin
            end
            4'b0010: begin
            end
            4'b0011: begin
            end
            4'b0100: begin
            end
            4'b0101: begin
            end
            4'b0110: begin
            end
            4'b0111: begin
            end
            4'b1000: begin
            end
            4'b1001: begin
            end
            4'b1010: begin
            end
            4'b1011: begin
            end
            4'b1100: begin
            end
            4'b1101: begin
            end
            4'b1110: begin
            end
            4'b1111: begin
            end
        endcase
    end

endmodule
